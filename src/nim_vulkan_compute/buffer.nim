## Vulkan Buffer Management
##
## High-level API for Vulkan buffer and memory management.

import ffi/types
import ffi/vulkan
import errors
import device

type
  VkcBufferUsage* = enum
    vbuStorageBuffer   ## Storage buffer for compute
    vbuUniformBuffer   ## Uniform buffer
    vbuTransferSrc     ## Transfer source
    vbuTransferDst     ## Transfer destination

  VkcMemoryType* = enum
    vmtDeviceLocal     ## Device-local memory (fastest)
    vmtHostVisible     ## Host-visible memory (for staging)
    vmtHostCoherent    ## Host-coherent memory (no flush needed)

  VkcBuffer* = ref object
    device*: VulkanDevice
    physicalDevice*: VulkanPhysicalDevice
    buffer*: VkBuffer
    memory*: VkDeviceMemory
    size*: VkDeviceSize
    usage*: VkcBufferUsage
    memType*: VkcMemoryType
    mapped*: pointer

proc findMemoryType*(physicalDevice: VulkanPhysicalDevice, typeFilter: uint32,
                     properties: uint32): int =
  ## Find a suitable memory type index.
  var memProps: VkPhysicalDeviceMemoryProperties
  vkGetPhysicalDeviceMemoryProperties(physicalDevice.handle, addr memProps)

  for i in 0 ..< int(memProps.memoryTypeCount):
    if (typeFilter and (1'u32 shl i)) != 0:
      if (memProps.memoryTypes[i].propertyFlags and properties) == properties:
        return i
  return -1

proc destroy*(buffer: VkcBuffer) =
  ## Destroy buffer and free memory.
  if buffer.memory != VK_DEVICE_MEMORY_NULL:
    vkFreeMemory(buffer.device.handle, buffer.memory, nil)
  if buffer.buffer != VK_BUFFER_NULL:
    vkDestroyBuffer(buffer.device.handle, buffer.buffer, nil)

proc map*(buffer: VkcBuffer): NvkResult[pointer] =
  ## Map buffer memory for CPU access.
  if buffer.mapped != nil:
    return ok(buffer.mapped)

  var data: pointer
  let res = vkMapMemory(buffer.device.handle, buffer.memory, 0, buffer.size, 0, addr data)
  if res != VK_SUCCESS:
    return err[pointer](ekMemoryMapFailed, "vkMapMemory failed", vkResult = res)

  buffer.mapped = data
  ok(data)

proc unmap*(buffer: VkcBuffer) =
  ## Unmap buffer memory.
  if buffer.mapped != nil:
    vkUnmapMemory(buffer.device.handle, buffer.memory)
    buffer.mapped = nil

proc `$`*(buffer: VkcBuffer): string =
  "VkcBuffer(size=" & $buffer.size & ", usage=" & $buffer.usage & ", memType=" & $buffer.memType & ")"
