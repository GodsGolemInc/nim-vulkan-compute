## The Vulkan device behind nim-compute's interface. Only nim-compute's
## `select` imports this module, under `-d:computeVulkan`; code above compute names the device
## "vulkan" and never sees Vulkan.
##
## - What Vulkan itself needs is `vk/core`, which nimony programs can use, too.
## - The library is opened when the device is (`vk/core`): a build with `-d:computeVulkan`
##   starts on a machine without Vulkan, and the device then refuses to open with `cekDevice`.
## - The kernels are `kernels.comp`, compiled to SPIR-V when the package is built
##   (`vk/kernels`); a kernel's pipeline is made the first time it is dispatched and kept. The
##   operations other than the ones below are nim-compute's `gpu_ops`, the same ones the Metal
##   and CUDA devices instantiate.
## - Buffers are passed by device address (decision 1). A dispatch writes its arguments -- the
##   buffers' addresses, the values, the thread count -- into the device's argument arena and
##   pushes the arena address (decision 2). The arena is reused after the next sync; when it is
##   full, the queued work is submitted and waited for first.
## - One command buffer per device; dispatches are recorded into it with a barrier between
##   them, and the host waits only at `sync` (decision 7).
## - Every buffer is memory the host can see (decision 6): `hostVisible` is true, the handle
##   is the host address, and copies in and out are memcpy (nim-compute has synced before
##   them). A buffer dropped while recorded work may still read it is freed after the next sync.
## - `launchKernel` (`Backend.kernel`) is nil: there is no compiler on the device to turn a
##   kernel source into SPIR-V at run time (decision 8).
## - `gemm` uses k_gemv_f32 for single-row FP32 projections and tiled k_gemm_<a>_<b> otherwise.
##
## Status (2026-12-16): nim-compute's conformance tests (`tests/external/test_vkc01_*.nim`) pass on
## a Pixel 6 (Mali-G78) and on MoltenVK (Apple M2), launchKernel's skipped.

import std/[tables, os]
import compute/[device, gpu_ops]
import ./vk/[core, kernels]

const
  arenaBytes = 4 shl 20      ## the argument arena of a device
  argsAlign = 16             ## where each dispatch's arguments start in the arena

type
  KernelStats* = object
    ## What the device has done since it opened (VKC-02, 05, 06).
    pipelinesCreated*: int     ## kernels whose pipeline was made
    launches*: int             ## dispatches recorded
    submits*: int              ## command buffers submitted (syncs, and full arenas)
    liveAllocations*: int      ## buffers holding device memory, the arena not counted
    deferredFrees*: int        ## buffers dropped while recorded work could read them

  DeviceInfo* = object
    ## The physical device that opened.
    name*: string
    apiVersion*: uint32
    subgroupSize*: int
    maxWorkGroupCount*: uint32

  Built = object
    pipeline: Pipeline
    localSize: int

  VulkanState = ref object of RootObj
    core: Core
    pairPointwise: bool
    info: DeviceInfo
    allocations: Table[pointer, Memory]       ## by host address, the buffer's handle
    deferred: seq[pointer]                    ## dropped while recorded work may read them
    arena: Memory
    arenaUsed: int
    pipelines: Table[string, Built]
    stats: KernelStats

  VulkanKernels = object
    ## nim-compute's `gpu_ops` instantiated for Vulkan.

proc stateOf(dev: Device): VulkanState {.raises: [].} =
  ## The state of a device that `newVulkanDevice` opened. Another backend's device reaching
  ## this is a bug of the caller.
  doAssert not dev.isNil and not dev.state.isNil and dev.state of VulkanState,
    "vulkan: not a device that newVulkanDevice opened"
  VulkanState(dev.state)

proc error(s: VulkanState): ComputeError =
  ## What `core` said when it returned false.
  computeErr(case s.core.fault
    of deviceFault: cekDevice
    of memoryFault: cekOutOfMemory
    of noFault, kernelFault, callFault, stuckFault: cekBackend, s.core.problem)

proc at(p: pointer, offset: int): pointer {.inline.} =
  ## `offset` bytes past `p`: the one place this module computes an address.
  cast[pointer](cast[uint](p) + uint(offset))

# --- memory ---------------------------------------------------------------

proc vkAlloc(dev: Device, bytes: int): Result[pointer, ComputeError] {.nimcall, raises: [], gcsafe.} =
  ## Zero-filled. No recorded work can read a new buffer, so the host writes it at once.
  let s = stateOf(dev)
  var m: Memory
  if not s.core.allocate(bytes, m): return err(s.error)
  zeroMem(m.host, m.bytes)
  s.allocations[m.host] = m
  s.stats.liveAllocations = s.allocations.len
  ok(m.host)

proc vkFree(dev: Device, handle: pointer, bytes: int) {.nimcall, raises: [], gcsafe.} =
  ## Now, unless recorded work may still read it: then after the next sync.
  let s = stateOf(dev)
  if s.core.recording:
    s.deferred.add handle
    inc s.stats.deferredFrees
    return
  if handle in s.allocations:
    s.core.release(s.allocations.getOrDefault(handle))
    s.allocations.del handle
  s.stats.liveAllocations = s.allocations.len

proc vkHostPointer(dev: Device, handle: pointer): pointer {.nimcall, raises: [], gcsafe.} =
  ## The handle is the host address of the mapped memory.
  handle

proc submitAndWait(s: VulkanState): Result[void, ComputeError] =
  ## The recorded work run to its end, its writes visible to the host; the arena free again.
  if s.core.recording: inc s.stats.submits
  if not s.core.finish(): return err(s.error)
  s.arenaUsed = 0
  ok()

proc vkSync(dev: Device): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  let s = stateOf(dev)
  ? submitAndWait(s)
  for handle in s.deferred:
    if handle in s.allocations:
      s.core.release(s.allocations.getOrDefault(handle))
      s.allocations.del handle
  s.deferred.setLen(0)
  s.stats.liveAllocations = s.allocations.len
  ok()

proc vkTrim(dev: Device): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  ## The device keeps no freed memory: every buffer goes back to the driver when it is
  ## dropped, or at the sync after (COMPUTE-15).
  ok()

proc vkCopyIn(dev: Device, handle: pointer, offset: int, src: pointer,
              bytes: int): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  ## nim-compute has synced before this; the memory is coherent.
  if bytes > 0: copyMem(at(handle, offset), src, bytes)
  ok()

proc vkCopyOut(dev: Device, handle: pointer, offset: int, dst: pointer,
               bytes: int): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  if bytes > 0: copyMem(dst, at(handle, offset), bytes)
  ok()

# --- kernels --------------------------------------------------------------

proc pipelineOf(s: VulkanState, kernel: string): Result[Built, ComputeError] =
  if kernel in s.pipelines: return ok(s.pipelines.getOrDefault(kernel))
  var found = -1
  for i, k in kernelBinaries:
    if k.name == kernel: found = i
  if found < 0:
    return err(computeErr(cekBackend, "vulkan: no kernel " & kernel))
  var b = Built(localSize: kernelBinaries[found].localSize)
  if not s.core.prepare(kernelBinaries[found].words, b.pipeline):
    return err(computeErr(cekBackend, s.core.problem & " (" & kernel & ")"))
  s.pipelines[kernel] = b
  inc s.stats.pipelinesCreated
  ok(b)

func valueAt(offset, size: int): int =
  ## Where a value of `size` bytes goes at or after `offset` in the argument block.
  let align = (if size >= 4: 4 elif size >= 2: 2 else: 1)
  (offset + align - 1) and not (align - 1)

proc dispatch(_: typedesc[VulkanKernels], dev: Device, kernel: string, buffers: openArray[Buffer],
              args: openArray[(pointer, int)], grid: array[3, int], group: int): Result[void, ComputeError] =
  ## One-dimensional (`group` 0): `grid[0]` threads in workgroups of the kernel's size, the
  ## thread count after the arguments. Otherwise `grid` workgroups of `group` threads, which
  ## must be the size the kernel was compiled for.
  let s = stateOf(dev)
  let p = ? pipelineOf(s, kernel)
  if group != 0 and group != p.localSize:
    return err(computeErr(cekBackend, "vulkan: " & kernel & " runs " & $p.localSize &
      " threads per group, asked for " & $group))
  # C's layout, which GLSL's scalar block layout is: each value at a multiple of its size up
  # to 4 (a bool at any byte, an int32, a float or a struct of them at 4), the thread count
  # at 4. A value of 8-byte alignment (a struct holding an int64) is not among gpu_ops' args.
  var bytes = 8 * buffers.len
  for a in args: bytes = valueAt(bytes, a[1]) + a[1]
  if group == 0: bytes = valueAt(bytes, 4) + 4
  if bytes > arenaBytes:
    return err(computeErr(cekShape, "vulkan: " & $bytes & " bytes of arguments for " & kernel))
  var groups = grid
  if group == 0:
    if grid[0] > int(high(uint32)):
      return err(computeErr(cekShape, "vulkan: " & $grid[0] & " threads in one launch"))
    let total = (grid[0] + p.localSize - 1) div p.localSize
    let x = min(total, int(s.info.maxWorkGroupCount))
    groups = [x, (total + x - 1) div x, 1]
  for i in 0 ..< 3:
    if groups[i] > int(s.info.maxWorkGroupCount):
      return err(computeErr(cekShape, "vulkan: " & $groups & " workgroups for " & kernel))
  if s.arenaUsed + bytes > arenaBytes:
    ? submitAndWait(s)   # the arena is full: run what reads it first
  let start = s.arenaUsed
  var pos = start
  for b in buffers:
    let handle = b.handle
    if handle notin s.allocations:
      return err(computeErr(cekBackend, "vulkan: a buffer of " & kernel & " is not this device's"))
    var address = s.allocations.getOrDefault(handle).address
    copyMem(at(s.arena.host, pos), addr address, 8)
    pos += 8
  for a in args:
    pos = start + valueAt(pos - start, a[1])
    if a[1] > 0: copyMem(at(s.arena.host, pos), a[0], a[1])
    pos += a[1]
  if group == 0:
    pos = start + valueAt(pos - start, 4)
    var count = uint32(grid[0])
    copyMem(at(s.arena.host, pos), addr count, 4)
  s.arenaUsed = (start + bytes + argsAlign - 1) and not (argsAlign - 1)
  if not s.core.record(p.pipeline, s.arena.address + uint64(start), uint32(groups[0]), uint32(groups[1]), uint32(groups[2])):
    return err(s.error)
  inc s.stats.launches
  markPending(dev)
  ok()

proc scratch(_: typedesc[VulkanKernels], dev: Device, floats: int): Result[Buffer, ComputeError] =
  ## Device memory, freed by its destructor after the next sync (`vkFree`).
  let bytes = floats * sizeof(float32)
  let handle = ? vkAlloc(dev, bytes)
  noteAllocated()
  ok(Buffer(device: dev, handle: handle, byteLen: bytes, host: handle))

proc vkDenseConv(dev: Device, x, w, y, bias, residual: Buffer, p: Conv1dParams
                 ): Result[void, ComputeError] =
  if p.stride in 2'i32..8'i32 and p.k == 2*p.stride and p.oc mod 4 == 0 and
      p.t >= 4 and (p.flags and 1) == 0:
    let tiles = (int(p.t)+4) div 4
    if tiles * int(p.stride) <= 65535*8:
      return VulkanKernels.dispatch(dev, "k_up_conv1d", [x, w, y, bias, residual],
          [arg(p)], [(tiles*int(p.stride)+7) div 8, (int(p.oc)+31) div 32, 1], 64)
  if p.k == 1 and p.stride == 0 and p.left == 0 and
      (p.flags and 1) != 0 and p.n mod 4 == 0 and p.oc mod 4 == 0:
    let pair = stateOf(dev).pairPointwise and p.ic mod 2 == 0 and p.wo mod 2 == 0 and p.xo mod 4 == 0
    let kernel = if pair: "k_dense_conv1d_pair" else: "k_dense_conv1d_1"
    return VulkanKernels.dispatch(dev, kernel,
        [x, w, y, bias, residual], [arg(p)], [(int(p.n)+31) div 32, (int(p.oc)+31) div 32, 1], 64)
  gpuConv1d[VulkanKernels](dev, x, w, y, bias, residual, p)

proc vkGemm(dev: Device, a, b, c: View, transA, transB, accumulate: bool
           ): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  ## One-row FP32 products use k_gemv_f32. The other products use tiles of 64 x 64, 256
  ## threads each, reading float32, float16 and bfloat16 operands where they are.
  let p = ? gemmParams(a, b, c, transA, transB, accumulate)
  if c.numel == 0: return ok()
  let r = c.dims.len
  let batches = if r == 3: c.dims[0] else: 1
  if p.m == 1 and a.dtype == dtFloat32 and b.dtype == dtFloat32:
    return VulkanKernels.dispatch(dev, "k_gemv_f32", [a.buffer, b.buffer, c.buffer], [arg(p)],
                                  [(c.dims[r - 1] + 31) div 32, 1, batches], 32)
  VulkanKernels.dispatch(dev, gemmKernel(p), [a.buffer, b.buffer, c.buffer], [arg(p)],
                         [(c.dims[r - 1] + 63) div 64, (c.dims[r - 2] + 63) div 64, batches], 256)

# --- the device -----------------------------------------------------------

proc open(): Result[VulkanState, ComputeError] =
  let s = VulkanState()
  if not s.core.open(narrow = true): return err(s.error)
  s.pairPointwise = getEnv("NIM_VK_POINTWISE") == "pair"
  s.info = DeviceInfo(name: s.core.name, apiVersion: s.core.apiVersion, maxWorkGroupCount: s.core.maxWorkGroupCount)
  if not s.core.allocate(arenaBytes, s.arena): return err(s.error)
  ok(s)

proc newVulkanDevice*(): Result[Device, ComputeError] {.raises: [].} =
  ## The first Vulkan device the kernels can run on, or `cekDevice` when there is no Vulkan
  ## library, no such device, or it lacks a feature the kernels use. nim-compute's `select`
  ## opens one per thread.
  let s = ? open()
  let dev = Device(
    caps: Capabilities(name: "vulkan", dtypes: {dtFloat32}, hostVisible: true),
    state: s,
    backend: Backend(
      alloc: vkAlloc, free: vkFree, hostPointer: vkHostPointer,
      copyIn: vkCopyIn, copyOut: vkCopyOut, sync: vkSync, trim: vkTrim,
      copyView: gpuCopyView[VulkanKernels], fill: gpuFill[VulkanKernels], gemm: vkGemm,
      gemvQ4K: gpuGemvQ4K[VulkanKernels], snakeBeta: gpuSnake[VulkanKernels], conv1d: vkDenseConv,
      unary: gpuUnary[VulkanKernels], unaryBackward: gpuUnaryBackward[VulkanKernels],
      binary: gpuBinary[VulkanKernels], reduce: gpuReduce[VulkanKernels],
      softmax: gpuSoftmax[VulkanKernels],
      rmsNorm: gpuRmsNorm[VulkanKernels], rmsNormBackward: gpuRmsNormBackward[VulkanKernels],
      rope: gpuRope[VulkanKernels], causalMask: gpuCausalMask[VulkanKernels],
      crossEntropyChunk: gpuCrossEntropyChunk[VulkanKernels],
      crossEntropyChunkBackward: gpuCrossEntropyChunkBackward[VulkanKernels],
      gatedDeltaRule: gpuGatedDeltaRule[VulkanKernels],
      gatedDeltaRuleBackward: gpuGatedDeltaRuleBackward[VulkanKernels],
      causalConv1d: gpuCausalConv1d[VulkanKernels],
      causalConv1dBackward: gpuCausalConv1dBackward[VulkanKernels],
      gatherRows: gpuGatherRows[VulkanKernels], scatterAddRows: gpuScatterAddRows[VulkanKernels],
      l2Normalize: gpuL2Normalize[VulkanKernels],
      l2NormalizeBackward: gpuL2NormalizeBackward[VulkanKernels],
      ssmScan: gpuSsmScan[VulkanKernels], ssmScanBackward: gpuSsmScanBackward[VulkanKernels],
      emaScan: gpuEmaScan[VulkanKernels], emaScanBackward: gpuEmaScanBackward[VulkanKernels],
      adamW: gpuAdamW[VulkanKernels]))
  # `kernel` (launchKernel) stays nil, cekUnsupported: a source cannot become SPIR-V where the
  # program runs.
  # The record of dropped NaN the kernels write into.
  ? openNanFlags(dev)
  ok(dev)

proc kernelStats*(dev: Device): KernelStats {.raises: [].} =
  ## The counts of a device `newVulkanDevice` opened.
  result = stateOf(dev).stats
  result.liveAllocations = stateOf(dev).allocations.len

proc deviceInfo*(dev: Device): DeviceInfo {.raises: [].} =
  ## The physical device behind a device `newVulkanDevice` opened.
  stateOf(dev).info

proc arenaSize*(): int {.raises: [].} =
  ## The bytes of a device's argument arena (VKC-05 fills it).
  arenaBytes
