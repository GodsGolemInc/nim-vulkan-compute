## What a kernel has to be for its floats to mean the same on every machine: nim-compute's
## CT-7, checked and enforced on the SPIR-V itself. Compiled by Nim 2 (for the kernels that are
## built in) and by nimony (for the ones a program receives while it runs).
##
## Fusing a*b + c is turned off here, by a decoration. The rest cannot be repaired in the
## compiled module, so `violation` names it: Vulkan rounds its division and square root as it
## likes, and its exp, log and the like have no bound that holds everywhere. nim-kernel-gen's
## `kg_div`, `kg_sqrt`, `kg_exp`, `kg_log` and `kg_tanh` take their place. `fma()` is fused
## because the source asks for it by name.

const
  spirvMagic* = 0x07230203'u32
  opExtInstImport = 11'u32
  opExtInst = 12'u32
  opExecutionMode = 16'u32
  opDecorate = 71'u32
  decorationNoContraction = 42'u32
  signedZeroInfNanPreserve = 4461'u32
  glslSetStart = 0x4C534C47'u32          ## "GLSL", the first word of "GLSL.std.450"

func contractible(op: uint32): bool =
  ## OpFAdd, OpFSub, OpFMul, OpFDiv, and the products of vectors and matrices.
  op == 129'u32 or op == 131'u32 or op == 133'u32 or op == 136'u32 or (op >= 142'u32 and op <= 148'u32)

func beforeAnnotations(op: uint32): bool =
  ## The sections before the annotations (SPIR-V 2.4): capabilities, extensions, imports,
  ## memory model, entry points, execution modes, debug names and sources.
  case op
  of 2'u32 .. 8'u32, 10'u32, 11'u32, 14'u32 .. 17'u32, 330'u32, 331'u32: true
  else: false

func broken*(words: seq[uint32]): bool =
  ## Not a SPIR-V module, or one whose instructions run past its end.
  if words.len <= 5 or words[0] != spirvMagic: return true
  var i = 5
  while i < words.len:
    let count = int(words[i] shr 16)
    if count == 0 or i + count > words.len: return true
    i += count
  result = false

func noContraction*(words: seq[uint32]): seq[uint32] =
  ## `words`, a module that is not `broken`, with an `OpDecorate <id> NoContraction` for
  ## every result of a contractible operation, placed where the annotations begin. One that
  ## has it already gets no second, which SPIR-V does not allow.
  result = @[]
  var ids: seq[uint32] = @[]
  var decorated: seq[uint32] = @[]
  var insertAt = -1
  var i = 5
  while i < words.len:
    let count = int(words[i] shr 16)
    let op = words[i] and 0xFFFF'u32
    if insertAt < 0 and not beforeAnnotations(op): insertAt = i
    if contractible(op) and count > 2: ids.add words[i + 2]
    if op == opDecorate and count == 3 and words[i + 2] == decorationNoContraction: decorated.add words[i + 1]
    i += count
  if insertAt < 0: insertAt = words.len
  for j in 0 ..< insertAt: result.add words[j]
  for id in ids:
    if id in decorated: continue
    result.add (3'u32 shl 16) or opDecorate
    result.add id
    result.add decorationNoContraction
  for j in insertAt ..< words.len: result.add words[j]

func onlyGuessed(words: seq[uint32]; root: uint32): bool =
  ## The square root `root` is only made an integer, as `kg_sqrt` does, which corrects it in
  ## integers. Any other use would let the GPU's rounding through.
  result = false
  var i = 5
  while i < words.len:
    let count = int(words[i] shr 16)
    let op = words[i] and 0xFFFF'u32
    if op == 109'u32 or op == 110'u32:              # OpConvertFToU, OpConvertFToS
      if count > 3 and words[i + 3] == root: result = true
    elif op == 62'u32 or op == 254'u32:             # OpStore, OpReturnValue: no result
      for j in i + 1 ..< i + count:
        if words[j] == root: return false
    elif op >= 61'u32 and op != opDecorate and op != 72'u32 or op == opExtInst:
      for j in i + 3 ..< i + count:
        if words[j] == root and not (op == opExtInst and j == i + 4): return false
    i += count

func violation*(words: seq[uint32]): string =
  ## Why the floats of a module that is not `broken` could differ between machines; "" when
  ## they do not. A module without float arithmetic always passes.
  result = ""
  var floats = false
  var keepsNan = false
  var glsl = 0'u32
  var i = 5
  while i < words.len:
    let count = int(words[i] shr 16)
    let op = words[i] and 0xFFFF'u32
    if contractible(op) or op == 127'u32 or (op >= 180'u32 and op <= 191'u32): floats = true
    if op == 136'u32 or op == 140'u32 or op == 141'u32:
      return "it divides floats with the GPU's own division; use nim-kernel-gen's kg_div"
    if op == opExecutionMode and count > 3 and words[i + 2] == signedZeroInfNanPreserve and words[i + 3] == 32'u32:
      keepsNan = true
    if op == opExtInstImport and count > 2 and words[i + 2] == glslSetStart: glsl = words[i + 1]
    if op == opExtInst and count > 4 and words[i + 3] == glsl and glsl != 0'u32:
      let what = words[i + 4]
      let guess = what == 31'u32 and onlyGuessed(words, words[i + 2])
      if what >= 13'u32 and what <= 32'u32 and not guess:        # Sin .. InverseSqrt
        return "it uses the GPU's own function " & $what & " of GLSL.std.450 (sqrt, exp, log, tanh and the like);" &
          " use nim-kernel-gen's kg_sqrt, kg_exp, kg_log or kg_tanh"
    i += count
  if floats and not keepsNan:
    return "it computes with floats and does not declare SignedZeroInfNanPreserve for 32 bits"
