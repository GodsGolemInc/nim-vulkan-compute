## E tests of VKC-07: on the Vulkan device, float32 division and square root
## give the CPU's bits, which are IEEE's correctly rounded ones (nim-compute's CT-7). Vulkan
## itself allows 2.5 ulp for x / y and derives sqrt from inversesqrt; the kernels compute both
## in integers (nim-kernel-gen's kg_div and kg_sqrt).
##
## CT-8 lets the device flush a subnormal operand or result to a zero of the same sign, and
## what follows a flushed operand is IEEE's (0 / 0 = NaN, x / 0 = Inf).
## So a quotient may also be the one of the flushed operands; every
## other result must equal the CPU's bit for bit.

import std/[unittest, math, strutils]
import compute
import nim_vulkan_compute/backend

let opened = newVulkanDevice()
if opened.isOk: echo "vulkan device: ", deviceInfo(opened.get).name
else: echo "no vulkan device: ", opened.error.msg

proc toBits(x: float32): uint32 =
  var v = x
  copyMem(addr result, addr v, 4)

proc fromBits(u: uint32): float32 =
  var v = u
  copyMem(addr result, addr v, 4)

proc upload(dev: Device, values: seq[float32]): View =
  result = newView(dev, dtFloat32, [values.len]).get
  var bytes = newSeq[byte](values.len * 4)
  if values.len > 0: copyMem(addr bytes[0], addr values[0], bytes.len)
  writeBytes(result.buffer, 0, bytes).get

proc floats(v: View): seq[float32] =
  var bytes = readBytes(v.buffer, v.offset, v.numel * 4).get
  result = newSeq[float32](v.numel)
  if v.numel > 0: copyMem(addr result[0], addr bytes[0], bytes.len)

proc subnormal(x: float32): bool =
  x != 0'f32 and abs(x) < 1.1754944e-38'f32

proc flushed(x: float32): float32 =
  ## CT-8's flush: a subnormal becomes the zero of its sign.
  if subnormal(x): (if signbit(x): -0'f32 else: 0'f32) else: x

proc same(got, want: float32): bool =
  ## The same bits, any NaN for a NaN.
  if want != want: got != got else: toBits(got) == toBits(want)

proc quotientAgrees(got, a, b: float32): bool =
  ## IEEE's a / b, or the quotient of the flushed operands, either possibly flushed itself.
  for want in [a / b, flushed(a) / flushed(b)]:
    if same(got, want) or same(got, flushed(want)): return true
  false

proc lcg(state: var uint64): uint32 =
  state = state * 6364136223846793005'u64 + 1442695040888963407'u64
  uint32(state shr 32)

suite "VKC-07: division and square root are IEEE's on the Vulkan device":
  # SPEC: VKC-07
  test "Given every float32 in [1, 4) When sqrt runs on the device Then each result has the CPU's bits":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      var xs = newSeq[float32](1 shl 24)
      for i in 0 ..< xs.len: xs[i] = fromBits(0x3F800000'u32 + uint32(i))
      let x = upload(dev, xs)
      let y = newView(dev, dtFloat32, [xs.len]).get
      check unary(uoSqrt, x, y).isOk
      check sync(dev).isOk
      let got = floats(y)
      var wrong = 0
      for i in 0 ..< xs.len:
        if toBits(got[i]) != toBits(sqrt(xs[i])):
          if wrong < 5: checkpoint("sqrt(" & $xs[i] & ") = " & $got[i] & ", the CPU's " & $sqrt(xs[i]))
          inc wrong
      check wrong == 0

  # SPEC: VKC-07
  test "Given 2^24 operand pairs over every exponent and the special values When a / b runs on the device Then each result has the CPU's bits":
    if opened.isErr: skip()
    else:
      let dev = opened.get
      let specials = [0'f32, -0'f32, Inf.float32, NegInf.float32, NaN.float32, 1'f32, -1'f32,
                      3.4028235e38'f32, 1.1754944e-38'f32, 1.0e-45'f32, 5.0e-39'f32, 3'f32, 7'f32]
      var a, b: seq[float32]
      for p in specials:
        for q in specials: (a.add p; b.add q)
      var s = 20261216'u64
      while a.len < 1 shl 24:
        # Any bit pattern but NaN's: every exponent, both signs, subnormals included.
        var u = lcg(s)
        var v = lcg(s)
        if (u and 0x7F800000'u32) == 0x7F800000'u32: u = u and 0xBFFFFFFF'u32
        if (v and 0x7F800000'u32) == 0x7F800000'u32: v = v and 0xBFFFFFFF'u32
        a.add fromBits(u)
        b.add fromBits(v)
      # Quotients near 1, where rounding has the most to do: b = a times a little.
      for i in 0 ..< 1 shl 20: b[a.len - 1 - i] = a[a.len - 1 - i] * fromBits(0x3F800000'u32 + (lcg(s) and 0xFF'u32))
      let av = upload(dev, a)
      let bv = upload(dev, b)
      let y = newView(dev, dtFloat32, [a.len]).get
      check binary(boDiv, av, bv, y).isOk
      check sync(dev).isOk
      let got = floats(y)
      var wrong = 0
      for i in 0 ..< a.len:
        let want = a[i] / b[i]
        if not quotientAgrees(got[i], a[i], b[i]):
          if wrong < 5:
            checkpoint(toHex(toBits(a[i])) & " / " & toHex(toBits(b[i])) & " = " & toHex(toBits(got[i])) &
                       ", the CPU's " & toHex(toBits(want)))
          inc wrong
      check wrong == 0
