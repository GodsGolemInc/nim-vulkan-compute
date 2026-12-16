## The Vulkan device behind nim-compute's interface. Only nim-compute's
## `select` imports this module, under `-d:computeVulkan`; code above compute names the device
## "vulkan" and never sees Vulkan.
##
## - The library is opened when the device is (`vk/api`): a build with `-d:computeVulkan`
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
import ./vk/[api, kernels]

const
  arenaBytes = 4 shl 20      ## the argument arena of a device
  argsAlign = 16             ## where each dispatch's arguments start in the arena
  requiredApi = vkMakeApiVersion(1, 2)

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

  Allocation = object
    buffer, memory: uint64
    address: uint64            ## the device address the kernels read
    bytes: int

  Pipeline = object
    module, pipeline: uint64
    localSize: int

  VulkanState = ref object of RootObj
    g: VulkanGlobal
    inst: VulkanInstanceApi
    d: VulkanDeviceApi
    instance, phys, device, queue: pointer
    family: uint32
    memoryType: uint32
    pairPointwise: bool
    info: DeviceInfo
    allocations: Table[pointer, Allocation]   ## by host address, the buffer's handle
    deferred: seq[pointer]                    ## dropped while recorded work may read them
    cmdPool, fence: uint64
    cmd: pointer
    recording: bool
    arena: Allocation
    arenaHost: pointer
    arenaUsed: int
    layout: uint64                            ## the one pipeline layout: an 8-byte push constant
    pipelines: Table[string, Pipeline]
    stats: KernelStats

  VulkanKernels = object
    ## nim-compute's `gpu_ops` instantiated for Vulkan.

proc stateOf(dev: Device): VulkanState {.raises: [].} =
  ## The state of a device that `newVulkanDevice` opened. Another backend's device reaching
  ## this is a bug of the caller.
  doAssert not dev.isNil and not dev.state.isNil and dev.state of VulkanState,
    "vulkan: not a device that newVulkanDevice opened"
  VulkanState(dev.state)

proc check(what: string, res: VkResult): Result[void, ComputeError] =
  if res == vkSuccess: return ok()
  err(computeErr(cekBackend, "vulkan " & what & ": VkResult " & $res))

proc at(p: pointer, offset: int): pointer {.inline.} =
  ## `offset` bytes past `p`: the one place this module computes an address.
  cast[pointer](cast[uint](p) + uint(offset))

# --- memory ---------------------------------------------------------------

proc allocate(s: VulkanState, bytes: int): Result[(Allocation, pointer), ComputeError] =
  ## A buffer of `bytes` (at least 1) in the device's memory type, bound, mapped and addressed.
  var a = Allocation(bytes: max(bytes, 1))
  var bi = VkBufferCreateInfo(sType: vkStructureTypeBufferCreateInfo, size: uint64(a.bytes),
    usage: vkBufferUsageStorageBuffer or vkBufferUsageShaderDeviceAddress or
           vkBufferUsageTransferSrc or vkBufferUsageTransferDst)
  ? check("createBuffer", s.d.createBuffer(s.device, addr bi, nil, addr a.buffer))
  var req: VkMemoryRequirements
  s.d.getBufferMemoryRequirements(s.device, a.buffer, addr req)
  if (req.memoryTypeBits and (1'u32 shl s.memoryType)) == 0:
    s.d.destroyBuffer(s.device, a.buffer, nil)
    return err(computeErr(cekBackend, "vulkan: a buffer cannot live in memory type " & $s.memoryType))
  var flags = VkMemoryAllocateFlagsInfo(sType: vkStructureTypeMemoryAllocateFlagsInfo,
                                        flags: vkMemoryAllocateDeviceAddress)
  var ai = VkMemoryAllocateInfo(sType: vkStructureTypeMemoryAllocateInfo, pNext: addr flags,
                                allocationSize: req.size, memoryTypeIndex: s.memoryType)
  let allocated = s.d.allocateMemory(s.device, addr ai, nil, addr a.memory)
  if allocated != vkSuccess:
    s.d.destroyBuffer(s.device, a.buffer, nil)
    return err(computeErr(cekOutOfMemory, "vulkan: cannot allocate " & $bytes & " bytes (VkResult " &
      $allocated & ")"))
  var host: pointer
  let bound = check("bindBufferMemory", s.d.bindBufferMemory(s.device, a.buffer, a.memory, 0))
  let mapped = if bound.isOk: check("mapMemory", s.d.mapMemory(s.device, a.memory, 0, vkWholeSize, 0, addr host))
               else: bound
  if mapped.isErr:
    s.d.destroyBuffer(s.device, a.buffer, nil)
    s.d.freeMemory(s.device, a.memory, nil)
    return err(mapped.error)
  var di = VkBufferDeviceAddressInfo(sType: vkStructureTypeBufferDeviceAddressInfo, buffer: a.buffer)
  a.address = s.d.getBufferDeviceAddress(s.device, addr di)
  ok((a, host))

proc release(s: VulkanState, a: Allocation) =
  ## The memory is unmapped by freeing it.
  s.d.destroyBuffer(s.device, a.buffer, nil)
  s.d.freeMemory(s.device, a.memory, nil)

proc vkAlloc(dev: Device, bytes: int): Result[pointer, ComputeError] {.nimcall, raises: [], gcsafe.} =
  ## Zero-filled. No recorded work can read a new buffer, so the host writes it at once.
  let s = stateOf(dev)
  let (a, host) = ? allocate(s, bytes)
  zeroMem(host, a.bytes)
  s.allocations[host] = a
  s.stats.liveAllocations = s.allocations.len
  ok(host)

proc vkFree(dev: Device, handle: pointer, bytes: int) {.nimcall, raises: [], gcsafe.} =
  ## Now, unless recorded work may still read it: then after the next sync.
  let s = stateOf(dev)
  if s.recording:
    s.deferred.add handle
    inc s.stats.deferredFrees
    return
  if handle in s.allocations:
    s.release(s.allocations.getOrDefault(handle))
    s.allocations.del handle
  s.stats.liveAllocations = s.allocations.len

proc vkHostPointer(dev: Device, handle: pointer): pointer {.nimcall, raises: [], gcsafe.} =
  ## The handle is the host address of the mapped memory.
  handle

proc submitAndWait(s: VulkanState): Result[void, ComputeError] =
  ## The recorded work run to its end, its writes visible to the host; the arena free again.
  if s.recording:
    var toHost = VkMemoryBarrier(sType: vkStructureTypeMemoryBarrier, srcAccessMask: vkAccessShaderWrite,
                                 dstAccessMask: vkAccessHostRead)
    s.d.cmdPipelineBarrier(s.cmd, vkPipelineStageComputeShader, vkPipelineStageHost, 0, 1, addr toHost,
                           0, nil, 0, nil)
    s.recording = false
    ? check("endCommandBuffer", s.d.endCommandBuffer(s.cmd))
    var cmd = s.cmd
    var submit = VkSubmitInfo(sType: vkStructureTypeSubmitInfo, commandBufferCount: 1, pCommandBuffers: addr cmd)
    ? check("queueSubmit", s.d.queueSubmit(s.queue, 1, addr submit, s.fence))
    inc s.stats.submits
    ? check("waitForFences", s.d.waitForFences(s.device, 1, addr s.fence, 1, high(uint64)))
    ? check("resetFences", s.d.resetFences(s.device, 1, addr s.fence))
    ? check("resetCommandBuffer", s.d.resetCommandBuffer(s.cmd, 0))
  s.arenaUsed = 0
  ok()

proc vkSync(dev: Device): Result[void, ComputeError] {.nimcall, raises: [], gcsafe.} =
  let s = stateOf(dev)
  ? submitAndWait(s)
  for handle in s.deferred:
    if handle in s.allocations:
      s.release(s.allocations.getOrDefault(handle))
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

proc pipelineOf(s: VulkanState, kernel: string): Result[Pipeline, ComputeError] =
  if kernel in s.pipelines: return ok(s.pipelines.getOrDefault(kernel))
  var found = -1
  for i, k in kernelBinaries:
    if k.name == kernel: found = i
  if found < 0:
    return err(computeErr(cekBackend, "vulkan: no kernel " & kernel))
  let k = kernelBinaries[found]
  var p = Pipeline(localSize: k.localSize)
  var words = k.words
  var si = VkShaderModuleCreateInfo(sType: vkStructureTypeShaderModuleCreateInfo,
                                    codeSize: csize_t(words.len * 4), pCode: addr words[0])
  ? check("createShaderModule " & kernel, s.d.createShaderModule(s.device, addr si, nil, addr p.module))
  var ci = VkComputePipelineCreateInfo(sType: vkStructureTypeComputePipelineCreateInfo,
    stage: VkPipelineShaderStageCreateInfo(sType: vkStructureTypePipelineShaderStageCreateInfo,
                                           stage: int32(vkShaderStageCompute), module: p.module, pName: "main"),
    layout: s.layout, basePipelineIndex: -1)
  let made = s.d.createComputePipelines(s.device, 0, 1, addr ci, nil, addr p.pipeline)
  if made != vkSuccess:
    s.d.destroyShaderModule(s.device, p.module, nil)
    return err(computeErr(cekBackend, "vulkan createComputePipelines " & kernel & ": VkResult " & $made))
  s.pipelines[kernel] = p
  inc s.stats.pipelinesCreated
  ok(p)

proc record(s: VulkanState): Result[void, ComputeError] =
  if not s.recording:
    var bi = VkCommandBufferBeginInfo(sType: vkStructureTypeCommandBufferBeginInfo, flags: vkCommandBufferOneTimeSubmit)
    ? check("beginCommandBuffer", s.d.beginCommandBuffer(s.cmd, addr bi))
    s.recording = true
  ok()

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
    copyMem(at(s.arenaHost, pos), addr address, 8)
    pos += 8
  for a in args:
    pos = start + valueAt(pos - start, a[1])
    if a[1] > 0: copyMem(at(s.arenaHost, pos), a[0], a[1])
    pos += a[1]
  if group == 0:
    pos = start + valueAt(pos - start, 4)
    var count = uint32(grid[0])
    copyMem(at(s.arenaHost, pos), addr count, 4)
  s.arenaUsed = (start + bytes + argsAlign - 1) and not (argsAlign - 1)
  ? record(s)
  var argsAddress = s.arena.address + uint64(start)
  s.d.cmdBindPipeline(s.cmd, vkPipelineBindPointCompute, p.pipeline)
  s.d.cmdPushConstants(s.cmd, s.layout, vkShaderStageCompute, 0, 8, addr argsAddress)
  s.d.cmdDispatch(s.cmd, uint32(groups[0]), uint32(groups[1]), uint32(groups[2]))
  # The next dispatch reads what this one wrote.
  var between = VkMemoryBarrier(sType: vkStructureTypeMemoryBarrier, srcAccessMask: vkAccessShaderWrite,
                                dstAccessMask: vkAccessShaderRead or vkAccessShaderWrite)
  s.d.cmdPipelineBarrier(s.cmd, vkPipelineStageComputeShader, vkPipelineStageComputeShader, 0, 1, addr between,
                         0, nil, 0, nil)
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

proc nameOf(chars: openArray[char]): string =
  for c in chars:
    if c == '\0': break
    result.add c

proc extensionNames(props: seq[VkExtensionProperties]): seq[string] =
  for p in props: result.add nameOf(p.extensionName)

proc instanceExtensions(g: VulkanGlobal): seq[string] =
  var count: uint32
  if g.enumerateInstanceExtensionProperties(nil, addr count, nil) != vkSuccess or count == 0: return
  var props = newSeq[VkExtensionProperties](count)
  if g.enumerateInstanceExtensionProperties(nil, addr count, addr props[0]) != vkSuccess: return
  extensionNames(props[0 ..< int(count)])

proc deviceExtensions(s: VulkanState, phys: pointer): seq[string] =
  var count: uint32
  if s.inst.enumerateDeviceExtensionProperties(phys, nil, addr count, nil) != vkSuccess or count == 0: return
  var props = newSeq[VkExtensionProperties](count)
  if s.inst.enumerateDeviceExtensionProperties(phys, nil, addr count, addr props[0]) != vkSuccess: return
  extensionNames(props[0 ..< int(count)])

type Features = object
  ## The chain of feature structures the kernels need, linked in place by `link`.
  base: VkPhysicalDeviceFeatures2
  address: VkPhysicalDeviceBufferDeviceAddressFeatures
  scalar: VkPhysicalDeviceScalarBlockLayoutFeatures
  storage8: VkPhysicalDevice8BitStorageFeatures
  storage16: VkPhysicalDevice16BitStorageFeatures
  int8: VkPhysicalDeviceShaderFloat16Int8Features

proc link(f: var Features) =
  f.base.sType = vkStructureTypePhysicalDeviceFeatures2
  f.address.sType = vkStructureTypePhysicalDeviceBufferDeviceAddressFeatures
  f.scalar.sType = vkStructureTypePhysicalDeviceScalarBlockLayoutFeatures
  f.storage8.sType = vkStructureTypePhysicalDevice8BitStorageFeatures
  f.storage16.sType = vkStructureTypePhysicalDevice16BitStorageFeatures
  f.int8.sType = vkStructureTypePhysicalDeviceShaderFloat16Int8Features
  f.base.pNext = addr f.address
  f.address.pNext = addr f.scalar
  f.scalar.pNext = addr f.storage8
  f.storage8.pNext = addr f.storage16
  f.storage16.pNext = addr f.int8
  f.int8.pNext = nil

proc missing(f: Features): seq[string] =
  ## The features the kernels use that the device lacks.
  if f.address.bufferDeviceAddress == 0: result.add "bufferDeviceAddress"
  if f.scalar.scalarBlockLayout == 0: result.add "scalarBlockLayout"
  if f.storage8.storageBuffer8BitAccess == 0: result.add "storageBuffer8BitAccess"
  if f.storage16.storageBuffer16BitAccess == 0: result.add "storageBuffer16BitAccess"
  if f.int8.shaderInt8 == 0: result.add "shaderInt8"
  if f.base.features.shaderInt16 == 0: result.add "shaderInt16"
  if f.base.features.shaderInt64 == 0: result.add "shaderInt64"

proc required(f: Features): Features =
  ## Only the features the kernels use, switched on.
  result.address.bufferDeviceAddress = 1
  result.scalar.scalarBlockLayout = 1
  result.storage8.storageBuffer8BitAccess = 1
  result.storage16.storageBuffer16BitAccess = 1
  result.int8.shaderInt8 = 1
  result.base.features.shaderInt16 = 1
  result.base.features.shaderInt64 = 1

proc suitability(s: VulkanState, phys: pointer): Result[uint32, string] =
  ## The compute queue family of `phys`, or why the kernels cannot run on it.
  var props: VkPhysicalDeviceProperties
  s.inst.getPhysicalDeviceProperties(phys, addr props)
  let name = nameOf(props.deviceName)
  if props.apiVersion < requiredApi:
    return err(name & " has Vulkan " & $vkApiMajor(props.apiVersion) & "." & $vkApiMinor(props.apiVersion) &
      ", below 1.2")
  var f: Features
  link(f)
  s.inst.getPhysicalDeviceFeatures2(phys, addr f.base)
  let lacks = missing(f)
  if lacks.len > 0:
    return err(name & " lacks " & $lacks)
  var nanSafe = VkPhysicalDeviceFloatControlsProperties(sType: vkStructureTypePhysicalDeviceFloatControlsProperties)
  var props2 = VkPhysicalDeviceProperties2(sType: vkStructureTypePhysicalDeviceProperties2, pNext: addr nanSafe)
  s.inst.getPhysicalDeviceProperties2(phys, addr props2)
  if nanSafe.shaderSignedZeroInfNanPreserveFloat32 == 0:
    return err(name & " does not keep NaN, Inf and signed zeros on request (shaderSignedZeroInfNanPreserveFloat32)")
  var count: uint32
  s.inst.getPhysicalDeviceQueueFamilyProperties(phys, addr count, nil)
  var families = newSeq[VkQueueFamilyProperties](count)
  if count > 0: s.inst.getPhysicalDeviceQueueFamilyProperties(phys, addr count, addr families[0])
  for i, fam in families:
    if (fam.queueFlags and vkQueueComputeBit) != 0 and fam.queueCount > 0:
      return ok(uint32(i))
  err(name & " has no compute queue")

proc open(): Result[VulkanState, ComputeError] =
  let g = openVulkan()
  if g.isErr:
    return err(computeErr(cekDevice, g.error))
  let s = VulkanState(g: g.get)
  # A portability driver (MoltenVK behind a loader) is listed only when asked for.
  var instanceExts: seq[string]
  var flags = 0'u32
  if "VK_KHR_portability_enumeration" in instanceExtensions(s.g):
    instanceExts.add "VK_KHR_portability_enumeration"
    flags = vkInstanceCreateEnumeratePortability
  var extNames = allocCStringArray(instanceExts)
  defer: deallocCStringArray(extNames)
  var app = VkApplicationInfo(sType: vkStructureTypeApplicationInfo, pApplicationName: "nim-vulkan-compute",
                              pEngineName: "nim-compute", apiVersion: requiredApi)
  var ii = VkInstanceCreateInfo(sType: vkStructureTypeInstanceCreateInfo, flags: flags, pApplicationInfo: addr app,
                                enabledExtensionCount: uint32(instanceExts.len), ppEnabledExtensionNames: extNames)
  let created = s.g.createInstance(addr ii, nil, addr s.instance)
  if created != vkSuccess:
    return err(computeErr(cekDevice, "vulkan: vkCreateInstance failed (VkResult " & $created & ")"))
  let inst = s.g.instanceApi(s.instance)
  if inst.isErr: return err(computeErr(cekDevice, inst.error))
  s.inst = inst.get
  var count: uint32
  ? check("enumeratePhysicalDevices", s.inst.enumeratePhysicalDevices(s.instance, addr count, nil))
  if count == 0:
    return err(computeErr(cekDevice, "vulkan: no physical device"))
  var physs = newSeq[pointer](count)
  ? check("enumeratePhysicalDevices", s.inst.enumeratePhysicalDevices(s.instance, addr count, addr physs[0]))
  var reasons: seq[string]
  for phys in physs:
    let family = suitability(s, phys)
    if family.isOk:
      s.phys = phys
      s.family = family.get
      break
    reasons.add family.error
  if s.phys.isNil:
    return err(computeErr(cekDevice, "vulkan: no device the kernels can run on: " & $reasons))
  var props: VkPhysicalDeviceProperties
  s.inst.getPhysicalDeviceProperties(s.phys, addr props)
  s.pairPointwise = getEnv("NIM_VK_POINTWISE") == "pair"
  s.info = DeviceInfo(name: nameOf(props.deviceName), apiVersion: props.apiVersion,
                      maxWorkGroupCount: min(props.limits.maxComputeWorkGroupCount[0],
                        min(props.limits.maxComputeWorkGroupCount[1], props.limits.maxComputeWorkGroupCount[2])))
  # Memory the host and the kernels both see: device-local first (a GPU on the CPU's memory),
  # else any host-visible coherent memory. A device without either is not taken (decision 6).
  var mem: VkPhysicalDeviceMemoryProperties
  s.inst.getPhysicalDeviceMemoryProperties(s.phys, addr mem)
  let shared = vkMemoryPropertyHostVisible or vkMemoryPropertyHostCoherent
  var chosen = -1
  for want in [shared or vkMemoryPropertyDeviceLocal, shared]:
    for i in 0 ..< int(mem.memoryTypeCount):
      if chosen < 0 and (mem.memoryTypes[i].propertyFlags and want) == want: chosen = i
  if chosen < 0:
    return err(computeErr(cekDevice, "vulkan: " & s.info.name & " has no memory the host can see"))
  s.memoryType = uint32(chosen)
  # The device: one compute queue, the features the kernels use, and VK_KHR_portability_subset
  # where the driver lists it (the specification requires it to be enabled then).
  var deviceExts: seq[string]
  if "VK_KHR_portability_subset" in deviceExtensions(s, s.phys):
    deviceExts.add "VK_KHR_portability_subset"
  var devExtNames = allocCStringArray(deviceExts)
  defer: deallocCStringArray(devExtNames)
  var have: Features
  link(have)
  var want = required(have)
  link(want)
  var priority = 1.0'f32
  var qi = VkDeviceQueueCreateInfo(sType: vkStructureTypeDeviceQueueCreateInfo, queueFamilyIndex: s.family,
                                   queueCount: 1, pQueuePriorities: addr priority)
  var di = VkDeviceCreateInfo(sType: vkStructureTypeDeviceCreateInfo, pNext: addr want.base,
                              queueCreateInfoCount: 1, pQueueCreateInfos: addr qi,
                              enabledExtensionCount: uint32(deviceExts.len), ppEnabledExtensionNames: devExtNames)
  let made = s.inst.createDevice(s.phys, addr di, nil, addr s.device)
  if made != vkSuccess:
    return err(computeErr(cekDevice, "vulkan: vkCreateDevice on " & s.info.name & " failed (VkResult " & $made & ")"))
  let d = s.inst.deviceApi(s.device)
  if d.isErr: return err(computeErr(cekDevice, d.error))
  s.d = d.get
  s.d.getDeviceQueue(s.device, s.family, 0, addr s.queue)
  var pool = VkCommandPoolCreateInfo(sType: vkStructureTypeCommandPoolCreateInfo,
                                     flags: vkCommandPoolResetCommandBuffer, queueFamilyIndex: s.family)
  ? check("createCommandPool", s.d.createCommandPool(s.device, addr pool, nil, addr s.cmdPool))
  var cba = VkCommandBufferAllocateInfo(sType: vkStructureTypeCommandBufferAllocateInfo, commandPool: s.cmdPool,
                                        commandBufferCount: 1)
  ? check("allocateCommandBuffers", s.d.allocateCommandBuffers(s.device, addr cba, addr s.cmd))
  var fi = VkFenceCreateInfo(sType: vkStructureTypeFenceCreateInfo)
  ? check("createFence", s.d.createFence(s.device, addr fi, nil, addr s.fence))
  var range = VkPushConstantRange(stageFlags: vkShaderStageCompute, offset: 0, size: 8)
  var li = VkPipelineLayoutCreateInfo(sType: vkStructureTypePipelineLayoutCreateInfo,
                                      pushConstantRangeCount: 1, pPushConstantRanges: addr range)
  ? check("createPipelineLayout", s.d.createPipelineLayout(s.device, addr li, nil, addr s.layout))
  let (arena, arenaHost) = ? allocate(s, arenaBytes)
  s.arena = arena
  s.arenaHost = arenaHost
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
