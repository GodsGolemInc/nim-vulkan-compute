# nim-vulkan-compute

The Vulkan device of nim-compute: nim-compute's operations on a Vulkan GPU, through the same
interface (`Backend`) as its CPU, Metal and CUDA devices.

The part below that interface (`vk/api`, `vk/core`, `vk/rules`) is compiled by nimony, too, and
can be used without nim-compute.

## Status

- Runs nim-compute's conformance tests on a Pixel 6 (Mali-G78, Android, Vulkan 1.4) and on
  macOS through MoltenVK (Apple M2): every test passes but the five launchKernel ones, which
  nim-compute runs on Metal and CUDA only (2026-12-16).
- `launchKernel` (a kernel from its source at run time) is not supported: the kernels are
  compiled to SPIR-V when the package is built.
- Runs the same tests on Linux with Intel's Iris Xe (Mesa, 2026-12-24), but for the layout
  test, which needs the Vulkan headers.
- A GPU without any memory the host can see is refused. A discrete one with such memory
  works: the backend, IEEE and nim-compute tests pass on an NVIDIA RTX 2000 Ada (Linux, 2026-12-24).
- After `vk/core` was split off (2026-12-24) the same tests ran on the Pixel 6 and on a
  Pixel 11 Pro XL (PowerVR C-Series): nothing failed.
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

## Speed

Measured on 2026-12-16, the best of 10 runs, timed until `sync`. On a Pixel 6 (Mali-G78), with
4M elements: add 15.3 ms, div 15.9 ms, sqrt 5.2 ms, exp 5.6 ms, tanh 5.5 ms; a 1024 x 1024 x 1024
gemm 144 ms (about 15 GFLOPS; nim-compute's CPU reference takes 2,181 ms on the same phone).
With the built-in `/`, `sqrt`, `exp` and `tanh` in place of the correctly rounded functions:
div 14.2 ms, sqrt 5.1 ms, exp 4.5 ms, tanh 4.4 ms, so correct rounding costs 0 to 25 %. On MoltenVK
(Apple M2) the runs varied by up to 2x, more than the differences; gemm took 3.1 to 4.4 ms.

## License

Apache-2.0
