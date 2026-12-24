## E tests of `vk/rules` (VKC-10 and 11): the SPIR-V of a kernel is looked at
## before it runs. Needs no device. A program that receives kernels asks the same rules.

import std/[unittest, strutils]
import nim_vulkan_compute/vk/[kernels, rules]

const
  header = @[spirvMagic, 0x00010500'u32, 0, 100, 0]
  glsl = @[(6'u32 shl 16) or 11, 1, 0x4C534C47'u32, 0x6474732E'u32, 0x3035342E'u32, 0]
  keepsNan = @[(4'u32 shl 16) or 16, 2, 4461'u32, 32]
  voidType = @[(2'u32 shl 16) or 19, 3'u32]

func float2(op, id: uint32): seq[uint32] = @[(5'u32 shl 16) or op, 4, id, 5, 6]
func ext(what: uint32): seq[uint32] = @[(6'u32 shl 16) or 12, 4, 7, 1, what, 5]

func decorations(words: seq[uint32]): int =
  var i = 5
  while i < words.len:
    if (words[i] and 0xFFFF'u32) == 71 and words[i + 2] == 42: inc result
    i += int(words[i] shr 16)

suite "VKC-10: no float operation of a kernel is fused":
  # SPEC: VKC-10
  test "Given a module that adds and multiplies floats When it is made ready Then each result is NoContraction once, however often that is done":
    let words = header & keepsNan & voidType & float2(133, 7) & float2(129, 8) & float2(142, 9)
    let once = noContraction(words)
    check decorations(words) == 0
    check decorations(once) == 3
    check noContraction(once) == once
    check not broken(once)
    # the annotations go behind the execution modes and before the types
    check once[0 ..< 9] == header & keepsNan
    check once[once.len - 17 .. ^1] == words[9 .. ^1]

suite "VKC-11: a kernel whose floats could differ between machines is refused with the reason":
  # SPEC: VKC-11
  test "Given a module with the GPU's own division, square root or exp, or without SignedZeroInfNanPreserve When it is checked Then the reason names it":
    for op in [136'u32, 140, 141]:
      check "kg_div" in violation(header & keepsNan & float2(op, 7))
    for what in [31'u32, 27, 28, 21, 26]:
      check "kg_sqrt" in violation(header & glsl & keepsNan & ext(what))
    for op in [129'u32, 131, 133, 184]:
      check "SignedZeroInfNanPreserve" in violation(header & float2(op, 7))
  test "Given a module without float arithmetic, or with fma, or with other functions When it is checked Then it passes":
    check violation(header & voidType & float2(128, 7)) == ""       # OpIAdd
    check violation(header & keepsNan & float2(129, 7)) == ""
    check violation(header & glsl & keepsNan & ext(50)) == ""       # Fma, asked for by name
    check violation(header & glsl & ext(38)) == ""                  # UMin
  test "Given a square root that is only a first guess for integers When it is checked Then it passes, and not when its value is used, too":
    let toUint = @[(4'u32 shl 16) or 109, 4, 10, 7]
    check violation(header & glsl & keepsNan & ext(31) & toUint) == ""
    check violation(header & glsl & keepsNan & ext(31) & toUint & @[(5'u32 shl 16) or 129, 4, 11, 7, 6]) != ""
    check violation(header & glsl & keepsNan & ext(31) & toUint & @[(3'u32 shl 16) or 62, 20, 7]) != ""
  test "Given bytes that are no SPIR-V When they are checked Then they are broken":
    check broken(@[])
    check broken(header)
    check broken(@[1'u32, 2, 3, 4, 5, 6])
    check broken(header & @[5'u32 shl 16, 1])                       # runs past the end
    check broken(header & @[0'u32, 1])                              # an instruction of no words
    check not broken(header & voidType)
  test "Given every kernel the device carries When it is checked Then it passes, except the one that needs a sine":
    # nim-kernel-gen has no kg_sin, and nim-compute's CT-9 has no bound for one yet.
    check kernelBinaries.len > 0
    for k in kernelBinaries:
      checkpoint k.name
      if k.name == "k_snake_beta": check "function 13 " in violation(k.words)
      else: check violation(k.words) == ""
