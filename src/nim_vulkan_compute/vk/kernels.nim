## The kernel table of the Vulkan device: every entry of `kernels.comp` compiled to SPIR-V
## when the package is built, with the workgroup size it was compiled
## for. The backend makes a pipeline of an entry the first time it is dispatched.

import ./spirv

type
  KernelBinary* = object
    name*: string
    localSize*: int        ## threads per workgroup (`local_size_x`)
    words*: seq[uint32]    ## the SPIR-V module

  KernelEntry = tuple[name, defines: string, localSize: int]

const kernelSource = staticRead("../kernels.comp")

proc entries(): seq[KernelEntry] {.compileTime.} =
  ## The kernels gpu_ops dispatches by name. One-dimensional kernels run 256 threads per
  ## workgroup; the others the size gpu_ops passes as `group`.
  for name in ["k_convert", "k_copy_bits", "k_fill"]:
    result.add (name, "-DK_" & name, 256)

proc build(): seq[KernelBinary] {.compileTime.} =
  for e in entries():
    result.add KernelBinary(name: e.name, localSize: e.localSize,
      words: compileKernel(kernelSource, e.defines & " -DLOCAL_SIZE=" & $e.localSize))

const kernelBinaries* = build()
