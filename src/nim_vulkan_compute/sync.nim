## Vulkan Synchronization Primitives
##
## High-level API for Vulkan fences and semaphores.

import ffi/types
import ffi/vulkan
import errors

type
  VkcFenceFlag* = enum
    vffSignaled = 0x01  ## Create fence in signaled state

  VkcFence* = ref object
    handle*: VkFence
    device*: VkDevice
    signaled*: bool

  VkcSemaphore* = ref object
    handle*: VkSemaphore
    device*: VkDevice

  ## Internal FFI descriptor types
  VkFenceCreateInfo = object
    stype: cint
    pNext: pointer
    flags: uint32

  VkSemaphoreCreateInfo = object
    stype: cint
    pNext: pointer
    flags: uint32

const
  VK_STRUCTURE_TYPE_FENCE_CREATE_INFO = 8
  VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO = 9
  VK_MAX_TIMEOUT* = high(uint64)

proc newVkcFence*(device: VkDevice, flags: set[VkcFenceFlag] = {}): NvkResult[VkcFence] =
  ## Create a new fence.
  var flagBits: uint32 = 0
  if vffSignaled in flags: flagBits = flagBits or 0x01

  var createInfo = VkFenceCreateInfo(
    stype: VK_STRUCTURE_TYPE_FENCE_CREATE_INFO,
    pNext: nil,
    flags: flagBits
  )

  var fence: VkFence
  let res = vkCreateFence(device, addr createInfo, nil, addr fence)
  if res != VK_SUCCESS:
    return err[VkcFence](ekFenceCreationFailed,
      "vkCreateFence failed", vkResult = res)

  ok(VkcFence(
    handle: fence,
    device: device,
    signaled: vffSignaled in flags
  ))

proc destroy*(fence: VkcFence) =
  ## Destroy a fence.
  if fence.handle != VK_FENCE_NULL:
    vkDestroyFence(fence.device, fence.handle, nil)
    fence.handle = VK_FENCE_NULL

proc isValid*(fence: VkcFence): bool =
  fence.handle != VK_FENCE_NULL

proc wait*(fence: VkcFence, timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for a fence to become signaled.
  var fenceHandle = fence.handle
  let res = vkWaitForFences(fence.device, 1, addr fenceHandle, VK_TRUE, timeout)
  case res
  of VK_SUCCESS:
    fence.signaled = true
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Fence wait timed out", vkResult = res)
  else:
    err[void](ekFenceWaitFailed, "vkWaitForFences failed", vkResult = res)

proc waitAll*(device: VkDevice, fences: openArray[VkcFence],
              timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for all fences to become signaled.
  if fences.len == 0:
    return ok()

  var handles: seq[VkFence]
  for f in fences:
    handles.add(f.handle)

  let res = vkWaitForFences(device, uint32(handles.len), addr handles[0], VK_TRUE, timeout)
  case res
  of VK_SUCCESS:
    for f in fences:
      f.signaled = true
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Fence wait timed out", vkResult = res)
  else:
    err[void](ekFenceWaitFailed, "vkWaitForFences failed", vkResult = res)

proc waitAny*(device: VkDevice, fences: openArray[VkcFence],
              timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for any fence to become signaled.
  if fences.len == 0:
    return ok()

  var handles: seq[VkFence]
  for f in fences:
    handles.add(f.handle)

  let res = vkWaitForFences(device, uint32(handles.len), addr handles[0], VK_FALSE, timeout)
  case res
  of VK_SUCCESS:
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Fence wait timed out", vkResult = res)
  else:
    err[void](ekFenceWaitFailed, "vkWaitForFences failed", vkResult = res)

proc reset*(fence: VkcFence): NvkResult[void] =
  ## Reset a fence to unsignaled state.
  var fenceHandle = fence.handle
  let res = vkResetFences(fence.device, 1, addr fenceHandle)
  if res != VK_SUCCESS:
    return err[void](ekFenceResetFailed,
      "vkResetFences failed", vkResult = res)
  fence.signaled = false
  ok()

proc resetAll*(device: VkDevice, fences: openArray[VkcFence]): NvkResult[void] =
  ## Reset multiple fences to unsignaled state.
  if fences.len == 0:
    return ok()

  var handles: seq[VkFence]
  for f in fences:
    handles.add(f.handle)

  let res = vkResetFences(device, uint32(handles.len), addr handles[0])
  if res != VK_SUCCESS:
    return err[void](ekFenceResetFailed,
      "vkResetFences failed", vkResult = res)

  for f in fences:
    f.signaled = false
  ok()

proc getStatus*(fence: VkcFence): NvkResult[bool] =
  ## Check if a fence is signaled without waiting.
  let res = vkGetFenceStatus(fence.device, fence.handle)
  case res
  of VK_SUCCESS:
    fence.signaled = true
    ok(true)
  of VK_NOT_READY:
    ok(false)
  else:
    err[bool](ekFenceWaitFailed, "vkGetFenceStatus failed", vkResult = res)

proc isSignaled*(fence: VkcFence): bool =
  ## Check if fence is signaled (cached value, call getStatus for fresh check).
  fence.signaled

# Semaphore operations

proc newVkcSemaphore*(device: VkDevice): NvkResult[VkcSemaphore] =
  ## Create a new semaphore.
  var createInfo = VkSemaphoreCreateInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
    pNext: nil,
    flags: 0
  )

  var semaphore: VkSemaphore
  let res = vkCreateSemaphore(device, addr createInfo, nil, addr semaphore)
  if res != VK_SUCCESS:
    return err[VkcSemaphore](ekSemaphoreCreationFailed,
      "vkCreateSemaphore failed", vkResult = res)

  ok(VkcSemaphore(
    handle: semaphore,
    device: device
  ))

proc destroy*(semaphore: VkcSemaphore) =
  ## Destroy a semaphore.
  if semaphore.handle != VK_SEMAPHORE_NULL:
    vkDestroySemaphore(semaphore.device, semaphore.handle, nil)
    semaphore.handle = VK_SEMAPHORE_NULL

proc isValid*(semaphore: VkcSemaphore): bool =
  semaphore.handle != VK_SEMAPHORE_NULL

proc `$`*(fence: VkcFence): string =
  "VkcFence(signaled=" & $fence.signaled & ")"

proc `$`*(semaphore: VkcSemaphore): string =
  "VkcSemaphore()"
