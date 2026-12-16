# The tests here run with the Vulkan device compiled into nim-compute's selection, so that
# nim-compute's conformance tests (test_vkc01_*.nim, VKC-01) open "vulkan".
switch("define", "computeVulkan")
