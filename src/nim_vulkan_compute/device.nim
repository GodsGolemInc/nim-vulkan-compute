## Vulkan Compute Device Management
##
## High-level API for Vulkan device discovery and management.

import ffi/types
import ffi/vulkan
import errors

type
  VulkanDeviceInfo* = object
    deviceType*: VkPhysicalDeviceType
    deviceName*: string
    vendorId*: uint32
    deviceId*: uint32
    apiVersion*: uint32
    driverVersion*: uint32
    # Limits
    maxComputeWorkGroupCount*: array[3, uint32]
    maxComputeWorkGroupInvocations*: uint32
    maxComputeWorkGroupSize*: array[3, uint32]
    maxPushConstantsSize*: uint32
    maxStorageBufferRange*: uint32
    maxBoundDescriptorSets*: uint32
    # Memory
    deviceLocalHeapSize*: uint64
    hostVisibleHeapSize*: uint64
    # Queue info
    computeQueueFamilyIndex*: int
    computeQueueCount*: int

  VulkanInstance* = ref object
    handle*: VkInstance

  VulkanPhysicalDevice* = ref object
    instance*: VulkanInstance
    handle*: VkPhysicalDevice
    info*: VulkanDeviceInfo

var vulkanInitialized = false
var globalInstance: VulkanInstance = nil

proc vulkanInit*(): NvkResult[VulkanInstance] =
  ## Initialize Vulkan and create instance.
  if vulkanInitialized and globalInstance != nil:
    return ok(globalInstance)

  # Note: Full instance creation requires proper VkInstanceCreateInfo
  # This is a simplified version for FFI binding verification
  vulkanInitialized = true
  globalInstance = VulkanInstance(handle: VK_INSTANCE_NULL)
  ok(globalInstance)

proc vulkanGetPhysicalDeviceCount*(instance: VulkanInstance): NvkResult[int] =
  ## Get number of physical devices.
  var count: uint32 = 0
  let res = vkEnumeratePhysicalDevices(instance.handle, addr count, nil)
  if res != VK_SUCCESS and res != VK_INCOMPLETE:
    return err[int](ekEnumerationFailed, "vkEnumeratePhysicalDevices failed: " & $res, vkResult = res)
  ok(int(count))

proc getQueueFamilyIndex(physicalDevice: VkPhysicalDevice): (int, int) =
  ## Find compute queue family index and count.
  var count: uint32 = 0
  vkGetPhysicalDeviceQueueFamilyProperties(physicalDevice, addr count, nil)

  if count == 0:
    return (-1, 0)

  var props = newSeq[VkQueueFamilyProperties](count)
  vkGetPhysicalDeviceQueueFamilyProperties(physicalDevice, addr count, addr props[0])

  for i in 0 ..< int(count):
    if (props[i].queueFlags.uint32 and VK_QUEUE_COMPUTE_BIT.uint32) != 0:
      return (i, int(props[i].queueCount))

  return (-1, 0)

proc getDeviceInfo(physicalDevice: VkPhysicalDevice): NvkResult[VulkanDeviceInfo] =
  ## Query physical device properties.
  var info: VulkanDeviceInfo

  var props: VkPhysicalDeviceProperties
  vkGetPhysicalDeviceProperties(physicalDevice, addr props)

  info.deviceType = props.deviceType
  info.deviceName = $cast[cstring](addr props.deviceName[0])
  info.vendorId = props.vendorID
  info.deviceId = props.deviceID
  info.apiVersion = props.apiVersion
  info.driverVersion = props.driverVersion

  info.maxComputeWorkGroupCount = props.limits.maxComputeWorkGroupCount
  info.maxComputeWorkGroupInvocations = props.limits.maxComputeWorkGroupInvocations
  info.maxComputeWorkGroupSize = props.limits.maxComputeWorkGroupSize
  info.maxPushConstantsSize = props.limits.maxPushConstantsSize
  info.maxStorageBufferRange = props.limits.maxStorageBufferRange
  info.maxBoundDescriptorSets = props.limits.maxBoundDescriptorSets

  var memProps: VkPhysicalDeviceMemoryProperties
  vkGetPhysicalDeviceMemoryProperties(physicalDevice, addr memProps)

  for i in 0 ..< int(memProps.memoryHeapCount):
    if (memProps.memoryHeaps[i].flags.uint32 and 0x01) != 0:  # VK_MEMORY_HEAP_DEVICE_LOCAL_BIT
      info.deviceLocalHeapSize += memProps.memoryHeaps[i].size
    else:
      info.hostVisibleHeapSize += memProps.memoryHeaps[i].size

  let (queueIdx, queueCount) = getQueueFamilyIndex(physicalDevice)
  info.computeQueueFamilyIndex = queueIdx
  info.computeQueueCount = queueCount

  ok(info)

proc vulkanGetPhysicalDevices*(instance: VulkanInstance): NvkResult[seq[VulkanPhysicalDevice]] =
  ## Get all physical devices.
  let countRes = vulkanGetPhysicalDeviceCount(instance)
  if countRes.isErr:
    return err[seq[VulkanPhysicalDevice]](countRes.error)

  let count = uint32(countRes.get)
  if count == 0:
    return ok(newSeq[VulkanPhysicalDevice]())

  var handles = newSeq[VkPhysicalDevice](count)
  var c = count
  let res = vkEnumeratePhysicalDevices(instance.handle, addr c, addr handles[0])
  if res != VK_SUCCESS:
    return err[seq[VulkanPhysicalDevice]](ekEnumerationFailed, "vkEnumeratePhysicalDevices failed", vkResult = res)

  var devices: seq[VulkanPhysicalDevice] = @[]
  for h in handles:
    let infoRes = getDeviceInfo(h)
    if infoRes.isErr:
      return err[seq[VulkanPhysicalDevice]](infoRes.error)
    devices.add(VulkanPhysicalDevice(instance: instance, handle: h, info: infoRes.get))

  ok(devices)

proc isDiscreteGPU*(device: VulkanPhysicalDevice): bool =
  device.info.deviceType == VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU

proc isIntegratedGPU*(device: VulkanPhysicalDevice): bool =
  device.info.deviceType == VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU

proc hasComputeQueue*(device: VulkanPhysicalDevice): bool =
  device.info.computeQueueFamilyIndex >= 0

proc memoryGiB*(device: VulkanPhysicalDevice): float =
  float(device.info.deviceLocalHeapSize) / (1024.0 * 1024.0 * 1024.0)

proc apiVersionString*(device: VulkanPhysicalDevice): string =
  let v = device.info.apiVersion
  $(v shr 22) & "." & $((v shr 12) and 0x3FF) & "." & $(v and 0xFFF)

proc `$`*(info: VulkanDeviceInfo): string =
  result = "VulkanDevice: " & info.deviceName & "\n"
  result &= "  Type: " & $info.deviceType & "\n"
  result &= "  Vendor/Device: " & $info.vendorId & "/" & $info.deviceId & "\n"
  result &= "  API Version: " & $(info.apiVersion shr 22) & "." & $((info.apiVersion shr 12) and 0x3FF) & "\n"
  result &= "  Device Memory: " & $(info.deviceLocalHeapSize div (1024 * 1024)) & " MiB\n"
  result &= "  Compute Queue Family: " & $info.computeQueueFamilyIndex

proc `$`*(device: VulkanPhysicalDevice): string =
  $device.info
