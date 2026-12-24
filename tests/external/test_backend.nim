## E tests of the Vulkan device (VKC-02 to 06). nim-compute's conformance tests
## (`nim testVulkan` there) are VKC-01. On a machine without a Vulkan device only VKC-03 runs;
## the others are skipped. `nim testAndroid` runs them on a phone over adb.

import std/[unittest, strutils]
import compute
import nim_vulkan_compute/backend
from nim_vulkan_compute/vk/core import libraryPattern
import nim_vendor_lib/vendor_lib

let opened = newVulkanDevice()
if opened.isOk: echo "vulkan device: ", deviceInfo(opened.get).name
else: echo "no vulkan device: ", opened.error.msg

proc mapItTo(s: seq[float32], x: float32): seq[float32] =
  result = s
  for v in result.mitems: v = x

proc floats(v: View): seq[float32] =
  var bytes = readBytes(v.buffer, v.offset, v.numel * 4).get
  result = newSeq[float32](v.numel)
  if v.numel > 0: copyMem(addr result[0], addr bytes[0], bytes.len)

proc upload(dev: Device, values: seq[float32]): View =
  result = newView(dev, dtFloat32, [values.len]).get
  var copied = values
  var bytes = newSeq[byte](values.len * 4)
  if values.len > 0: copyMem(addr bytes[0], addr copied[0], bytes.len)
  writeBytes(result.buffer, 0, bytes).get

suite "VKC-03: a build with the Vulkan device on a machine without one":
  # SPEC: VKC-03
  test "Given the device's library names When the device is opened Then the names are systemDynlib's, and without a device it is refused with cekDevice":
    check libraryPattern() == systemDynlib("vulkan",
      macosPath = "(libvulkan.1|libMoltenVK|/opt/homebrew/lib/libvulkan.1|/opt/homebrew/lib/libMoltenVK).dylib",
      linuxName = (when defined(android): "libvulkan.so" else: "libvulkan.so(.1|)"),
      windowsName = "vulkan-1.dll")
    if opened.isOk:
      skip()
    else:
      check opened.error.kind == cekDevice
      check "vulkan" in opened.error.msg

suite "VKC-02, 04, 05, 06: on a Vulkan device":
  # SPEC: VKC-02
  test "Given one kernel dispatched 1,000 times When it runs Then its pipeline is made once":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      let x = newView(dev, dtFloat32, [64]).get
      check fill(x, 1.0).isOk
      check sync(dev).isOk
      let first = kernelStats(dev)
      for i in 0 ..< 1000: check fill(x, float(i)).isOk
      check sync(dev).isOk
      let after = kernelStats(dev)
      check after.pipelinesCreated == first.pipelinesCreated
      check after.launches - first.launches == 1000
      check floats(x)[63] == 999.0'f32

  # SPEC: VKC-04
  test "Given a result on the device When the host reads it Then it is read in place, with no copy counted":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      check dev.caps.hostVisible
      let y = newView(dev, dtFloat32, [8]).get
      check fill(y, -2.0).isOk
      let toHost = transferStats(dev).toHost
      check floats(y) == newSeq[float32](8).mapItTo(-2.0'f32)
      check hostPointer(y.buffer).isOk
      check transferStats(dev).toHost == toHost

  # SPEC: VKC-05
  test "Given more dispatches than the argument arena holds, queued without a sync When they run Then each wrote in order":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      let slots = 64
      let v = newView(dev, dtFloat32, [slots]).get
      check sync(dev).isOk
      let before = kernelStats(dev)
      # One fill takes 80 bytes of arena (an address, a layout, its bits, the count), so this
      # fills the arena twice over: two submits before the sync's.
      let n = 2 * arenaSize() div 80 + 7
      for i in 0 ..< n:
        let one = viewOf(v.buffer, dtFloat32, [1], offset = (i mod slots) * 4).get
        check fill(one, float(i)).isOk
      check sync(dev).isOk
      check kernelStats(dev).submits - before.submits >= 3
      let got = floats(v)
      var bad = 0
      for j in 0 ..< slots:
        var last = j
        while last + slots < n: last += slots
        if got[j] != float32(last): inc bad
      check bad == 0

  # SPEC: VKC-06
  test "Given a buffer dropped while recorded work reads it When the device syncs Then the result is right and the memory goes back only then":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      check sync(dev).isOk
      let y = newView(dev, dtFloat32, [256]).get
      let live = kernelStats(dev).liveAllocations
      let deferred = kernelStats(dev).deferredFrees
      block:
        let x = upload(dev, newSeq[float32](256).mapItTo(3.5'f32))
        check copy(x, y).isOk
      check kernelStats(dev).deferredFrees - deferred == 1
      check kernelStats(dev).liveAllocations == live + 1
      check sync(dev).isOk
      check kernelStats(dev).liveAllocations == live
      check floats(y) == newSeq[float32](256).mapItTo(3.5'f32)

  # SPEC: VKC-01
  test "Single-row projection with offsets, batch, transposed weights and accumulation":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      let n = 35
      let x = upload(dev, @[0'f32,1,2,3,4,5,6])
      let a = viewOf(x.buffer, dtFloat32, [2,3,1], offset=4).get
      var weights = newSeq[float32](2*n*3)
      for i in 0..<weights.len: weights[i] = float32(i mod 13)
      let w = upload(dev, weights)
      let b = viewOf(w.buffer, dtFloat32, [2,n,3]).get
      let c = newView(dev, dtFloat32, [2,1,n]).get
      check fill(c, 7.0).isOk
      check gemm(a, b, c, true, true, accumulate=true).isOk
      let got = floats(c)
      for i in 0..<got.len:
        var expected = 7'f32
        for k in 0..<3: expected += float32(1 + 3*(i div n) + k)*weights[3*i+k]
        check got[i] == expected

  # SPEC: VKC-01
  test "Q4_K with packed high scale bits, multiple blocks and nonuniform inputs":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      const rows = 37
      const cols = 512
      var packed = newSeq[byte](rows*288)
      var expected = newSeq[float32](rows)
      var input = newSeq[float32](cols)
      for i in 0..<cols: input[i] = float32(i mod 7 - 3) / 8
      for row in 0..<rows:
        for b in 0..1:
          let off = (2*row+b)*144
          packed[off+1] = 0x20 # 1/128
          packed[off+3] = 0x24 # 1/64
          for g in 0..7:
            let sc = (row+g*11+b*17) mod 64
            let mn = (row*3+g*5+b*13) mod 64
            let i = off+4+(g mod 4)
            if g < 4:
              packed[i] = byte(sc)
              packed[i+4] = byte(mn)
            else:
              packed[i] = packed[i] or byte((sc shr 4) shl 6)
              packed[i+4] = packed[i+4] or byte((mn shr 4) shl 6)
              packed[i+8] = byte((sc mod 16)+16*(mn mod 16))
            for j in 0..31:
              let q = (g+row+b+j) mod 16
              let p = off+16+32*(g div 2)+j
              packed[p] = packed[p] or byte(q shl (4*(g mod 2)))
              expected[row] += input[b*256+g*32+j]*float32(sc*q-2*mn)/128
      let w = allocBuffer(dev,packed.len).get
      writeBytes(w,0,packed).get
      let x = upload(dev,input)
      let y = newView(dev,dtFloat32,[rows]).get
      check gemvQ4K(w,x.buffer,y.buffer,rows,cols-1).isErr
      check gemvQ4K(w,x.buffer,y.buffer,rows+1,cols).isErr
      check gemvQ4K(w,x.buffer,y.buffer,rows,cols).isOk
      check floats(y) == expected
