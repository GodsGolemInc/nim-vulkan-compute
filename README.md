# nim-vulkan-compute

Vulkan compute backend for Nim ML framework (SPIR-V).

## Status

**Development Version (v0.0.x)** - Not production ready.

### Warning

This library has NOT been tested on actual Vulkan hardware. Current tests only verify:
- FFI type definitions and enum values
- Error handling logic
- Data structure creation
- String representations

**The following are NOT tested:**
- Actual Vulkan hardware interaction
- Real FFI function calls to Vulkan libraries
- GPU memory allocation
- SPIR-V shader compilation and execution
- Compute pipeline creation
- Synchronization primitives (Fences, Semaphores)
- Push constants

Use at your own risk until hardware testing is complete.

## Requirements

- Nim >= 2.0.0
- Vulkan SDK (for runtime)
- GPU with Vulkan support

## Installation

```bash
nimble install nim_vulkan_compute
```

## Usage

```nim
import nim_vulkan_compute

# Initialize Vulkan
let instRes = vkCreateInstance()
if instRes.isOk:
  let inst = instRes.get

  # Enumerate physical devices
  let devicesRes = inst.enumeratePhysicalDevices()
  if devicesRes.isOk:
    echo "Found ", devicesRes.get.len, " Vulkan devices"
```

## Running Tests

```bash
# Without Vulkan hardware (type/error tests only)
nimble test

# With Vulkan hardware
nim c -d:testWithVulkan -r tests/test_all.nim
```

## License

Apache-2.0
