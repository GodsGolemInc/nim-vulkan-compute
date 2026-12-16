## VKC-01: nim-compute's conformance tests `test_buffer_device.nim`, run as they are with the
## Vulkan device compiled in (`config.nims` here defines computeVulkan). They check every device
## the build has, "vulkan" among them, against their own references.
# SPEC: VKC-01

include "../../../nim-compute/tests/external/test_buffer_device.nim"
