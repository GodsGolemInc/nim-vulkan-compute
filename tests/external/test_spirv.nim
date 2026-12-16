## I test: what `vk/spirv` does to every kernel the device carries (VKC-08).
## Reads the SPIR-V words the build made; needs no device.

import std/[unittest, sets]
import nim_vulkan_compute/vk/kernels

const
  opExecutionMode = 16'u32
  opDecorate = 71'u32
  decorationNoContraction = 42'u32
  modeSignedZeroInfNanPreserve = 4461'u32
  contractible = [129'u32, 131, 133, 136]   ## OpFAdd, OpFSub, OpFMul, OpFDiv

suite "VKC-08: the kernels are compiled without fusion and keep NaN":
  # SPEC: VKC-08
  test "Given every kernel's SPIR-V When its instructions are read Then each float add, subtract, multiply and divide is NoContraction, and NaN, Inf and signed zeros are kept":
    check kernelBinaries.len > 0
    for k in kernelBinaries:
      checkpoint k.name
      let w = k.words
      check w[0] == 0x07230203'u32
      var results, decorated: HashSet[uint32]
      var keepsNan = false
      var i = 5
      while i < w.len:
        let count = int(w[i] shr 16)
        let op = w[i] and 0xFFFF'u32
        if op in contractible: results.incl w[i + 2]
        if op == opDecorate and count == 3 and w[i + 2] == decorationNoContraction: decorated.incl w[i + 1]
        if op == opExecutionMode and count >= 4 and w[i + 2] == modeSignedZeroInfNanPreserve and w[i + 3] == 32:
          keepsNan = true
        i += count
      check results <= decorated
      check keepsNan
