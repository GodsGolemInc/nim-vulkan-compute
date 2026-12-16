# nim-vulkan-compute

The Vulkan device of nim-compute: nim-compute's operations on a Vulkan GPU, through the same
interface (`Backend`) as its CPU, Metal and CUDA devices.

## Status

- Runs nim-compute's conformance tests on a Pixel 6 (Mali-G78, Android, Vulkan 1.4) and on
  macOS through MoltenVK (Apple M2): every test passes but the five launchKernel ones, which
  nim-compute runs on Metal and CUDA only (2026-12-16).
- `launchKernel` (a kernel from its source at run time) is not supported: the kernels are
  compiled to SPIR-V when the package is built.
- A GPU without host-visible memory (a discrete GPU) is refused for now.
- The older Vulkan wrapper under `src/nim_vulkan_compute/ffi` and the modules on it are not used
  by the device and have still never run on hardware.

## Requirements

- Nim 2.2 or later.
- To build: `glslc` (the Android NDK's `shader-tools`, Homebrew's `shaderc`, or `-d:glslc=<path>`).
- To run: Vulkan 1.2 with bufferDeviceAddress, scalarBlockLayout, 8/16-bit storage,
  shaderInt8/16/64 and `shaderSignedZeroInfNanPreserveFloat32`; on macOS, MoltenVK.
- nim-compute, nim-kernel-gen, llm-quantize and nim-vendor-lib beside this repository (`nim.cfg`).

## Usage

Build the program with `-d:computeVulkan` and ask nim-compute for the device by name:

```nim
import compute

let dev = selectDevice("vulkan")   # or "auto"
if dev.isErr: echo dev.error.msg    # cekDevice on a machine without a usable Vulkan device
```

## Tests

```bash
nimble test        # this machine (MoltenVK on macOS); without a Vulkan device most are skipped
nim testAndroid    # the same tests on the Android device adb reaches, built with the NDK
```

`tests/external/test_vkc01_*.nim` are nim-compute's conformance tests (VKC-01), run here with the
Vulkan device compiled in.

## License

Apache-2.0
