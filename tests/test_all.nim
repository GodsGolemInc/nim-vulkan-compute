## nim-vulkan-compute Test Suite

import unittest
import strutils
import ../src/nim_vulkan_compute

suite "FFI Types":
  test "VkResult enum values":
    check VK_SUCCESS == VkResult(0)
    check VK_NOT_READY == VkResult(1)
    check VK_TIMEOUT == VkResult(2)
    check VK_ERROR_OUT_OF_HOST_MEMORY == VkResult(-1)
    check VK_ERROR_OUT_OF_DEVICE_MEMORY == VkResult(-2)
    check VK_ERROR_DEVICE_LOST == VkResult(-4)

  test "VkResult string representation":
    check $VK_SUCCESS == "VK_SUCCESS"
    check $VK_NOT_READY == "VK_NOT_READY"
    check $VK_TIMEOUT == "VK_TIMEOUT"

  test "Handle null checks":
    check VK_INSTANCE_NULL == VkInstance(nil)
    check VK_DEVICE_NULL == VkDevice(nil)
    check VK_BUFFER_NULL == VkBuffer(0)

  test "Physical device type enum":
    check VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU == VkPhysicalDeviceType(2)
    check VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU == VkPhysicalDeviceType(1)

  test "Queue flags":
    check (VK_QUEUE_COMPUTE_BIT.cuint and 0x02) != 0
    check (VK_QUEUE_TRANSFER_BIT.cuint and 0x04) != 0

  test "Descriptor types":
    check VK_DESCRIPTOR_TYPE_STORAGE_BUFFER == VkDescriptorType(7)
    check VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER == VkDescriptorType(6)

  test "Pipeline bind point":
    check VK_PIPELINE_BIND_POINT_COMPUTE == VkPipelineBindPoint(1)

  test "Special values":
    check VK_TRUE == VkBool32(1)
    check VK_FALSE == VkBool32(0)
    check VK_WHOLE_SIZE == high(uint64)

suite "Error Handling":
  test "Create Ok result":
    let r = ok(42)
    check r.isOk == true
    check r.get == 42

  test "Create Err result":
    let r = err[int](ekDeviceLost)
    check r.isOk == false
    check r.error.kind == ekDeviceLost

  test "getOr returns default on error":
    let r = err[int](ekDeviceLost)
    check r.getOr(100) == 100

  test "vkResultToNvk converts success":
    let r = vkResultToNvk(VK_SUCCESS)
    check r.isOk == true

  test "vkResultToNvk converts errors":
    let r1 = vkResultToNvk(VK_NOT_READY)
    check r1.isOk == false
    check r1.error.kind == ekNotReady

    let r2 = vkResultToNvk(VK_ERROR_OUT_OF_DEVICE_MEMORY)
    check r2.isOk == false
    check r2.error.kind == ekOutOfDeviceMemory

    let r3 = vkResultToNvk(VK_ERROR_DEVICE_LOST)
    check r3.isOk == false
    check r3.error.kind == ekDeviceLost

  test "vkResultToNvk with value":
    let r = vkResultToNvk(VK_SUCCESS, 42)
    check r.isOk == true
    check r.get == 42

  test "NvkError string representation":
    let e = NvkError(kind: ekDeviceLost, message: "GPU lost", vkResult: VK_ERROR_DEVICE_LOST)
    let s = $e
    check "Device lost" in s

echo "nim-vulkan-compute v0.0.1 - All tests passed!"
