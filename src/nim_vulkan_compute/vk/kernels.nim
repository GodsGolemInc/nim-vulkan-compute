## The kernel table of the Vulkan device: every entry of `kernels.comp` compiled to SPIR-V
## when the package is built, with the workgroup size it was compiled
## for. The backend makes a pipeline of an entry the first time it is dispatched.

import std/strutils
import kernel_gen
import compute/gpu_ops
import ./spirv

type
  KernelBinary* = object
    name*: string
    localSize*: int        ## threads per workgroup (`local_size_x`)
    words*: seq[uint32]    ## the SPIR-V module

  KernelEntry = tuple[name, defines: string, localSize: int]

const
  preludeMarker = "// nim-kernel-gen: glslPrelude"
  kernelSource = withElementwiseKernels(staticRead("../kernels.comp"), elementwiseKernelsGlsl)

proc withPrelude(source: string): string {.compileTime.} =
  ## `source` with its one `preludeMarker` line replaced by nim-kernel-gen's `glslPrelude`.
  doAssert source.count(preludeMarker) == 1, "kernels.comp needs exactly one " & preludeMarker
  source.replace(preludeMarker, glslPrelude)

proc entries(): seq[KernelEntry] {.compileTime.} =
  ## The kernels gpu_ops dispatches by name. One-dimensional kernels run 256 threads per
  ## workgroup; the others the size gpu_ops passes as `group`: 256 for the tiled product
  ## (`k_gemm_<a>_<b>`, by the operands' dtype codes), 16 groups of 32 for the scans
  ## (`deltaRowsPerGroup * 32`, by R, the state rows a thread holds).
  for name in ["k_convert", "k_copy_bits", "k_fill", "k_reduce", "k_softmax", "k_rms_norm",
               "k_rms_scale", "k_rms_norm_dx", "k_rms_norm_dw", "k_rope", "k_causal_mask",
               "k_ce_chunk", "k_ce_chunk_backward", "k_delta_reduce", "k_ssm_reduce_bc",
               "k_ssm_reduce_dt", "k_conv1d", "k_conv1d_dx", "k_conv1d_dw", "k_gather_rows",
               "k_scatter_add_rows", "k_l2_normalize", "k_l2_normalize_backward", "k_ema_scan",
               "k_ema_scan_backward", "k_ema_dp", "k_adamw", "k_binary", "k_unary",
               "k_unary_backward"]:
    result.add (name, "-DK_" & name, 256)
  result.add ("k_snake_beta", "-DK_SNAKE_BETA", 128)
  result.add ("k_up_conv1d", "-DK_DENSE_CONV1D -DUP_TWO", 64)
  result.add ("k_dense_conv1d", "-DK_DENSE_CONV1D", 64)
  result.add ("k_dense_conv1d_pair", "-DK_DENSE_CONV1D -DDENSE_TAPS=1 -DPAIR_K", 64)
  result.add ("k_dense_conv1d_1", "-DK_DENSE_CONV1D -DDENSE_TAPS=1", 64)
  result.add ("k_gemv_q4k", "-DK_GEMV_Q4K", 32)
  result.add ("k_gemv_f32", "-DK_GEMV_F32", 32)
  for a in 0 .. 2:
    for b in 0 .. 2:
      result.add ("k_gemm_" & $a & "_" & $b, "-DK_GEMM -DGEMM_AC=" & $a & " -DGEMM_BC=" & $b, 256)
  for (family, define) in [("k_delta_forward_", "K_DELTA_FORWARD"), ("k_delta_backward_", "K_DELTA_BACKWARD"),
                           ("k_ssm_forward_", "K_SSM_FORWARD"), ("k_ssm_backward_", "K_SSM_BACKWARD")]:
    for r in [1, 2, 4, 8]:
      result.add (family & $r, "-D" & define & " -DR=" & $r, 512)

proc build(): seq[KernelBinary] {.compileTime.} =
  for e in entries():
    result.add KernelBinary(name: e.name, localSize: e.localSize,
      words: compileKernel(withPrelude(kernelSource), e.defines & " -DLOCAL_SIZE=" & $e.localSize))

const kernelBinaries* = build()
