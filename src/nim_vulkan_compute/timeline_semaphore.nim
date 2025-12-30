## Vulkan Timeline Semaphore
##
## High-level API for Vulkan timeline semaphores (VK_KHR_timeline_semaphore / Vulkan 1.2).
## Timeline semaphores provide 64-bit counter-based synchronization.

import ffi/types
import ffi/vulkan
import errors

type
  VkcTimelineSemaphore* = ref object
    ## Timeline semaphore with 64-bit counter value.
    handle*: VkSemaphore
    device*: VkDevice
    initialValue*: uint64

  ## FFI structure types
  VkSemaphoreTypeCreateInfo = object
    stype: cint
    pNext: pointer
    semaphoreType: cint
    initialValue: uint64

  VkSemaphoreCreateInfoExt = object
    stype: cint
    pNext: pointer
    flags: uint32

  VkSemaphoreWaitInfo = object
    stype: cint
    pNext: pointer
    flags: uint32
    semaphoreCount: uint32
    pSemaphores: ptr VkSemaphore
    pValues: ptr uint64

  VkSemaphoreSignalInfo = object
    stype: cint
    pNext: pointer
    semaphore: VkSemaphore
    value: uint64

const
  VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO = 9
  VK_STRUCTURE_TYPE_SEMAPHORE_TYPE_CREATE_INFO = 1000207002
  VK_STRUCTURE_TYPE_SEMAPHORE_WAIT_INFO = 1000207004
  VK_STRUCTURE_TYPE_SEMAPHORE_SIGNAL_INFO = 1000207005
  VK_SEMAPHORE_TYPE_BINARY = 0
  VK_SEMAPHORE_TYPE_TIMELINE = 1
  VK_SEMAPHORE_WAIT_ANY_BIT = 0x00000001
  VK_MAX_TIMEOUT* = high(uint64)

# Creation and destruction

proc newTimelineSemaphore*(device: VkDevice, initialValue: uint64 = 0): NvkResult[VkcTimelineSemaphore] =
  ## Create a new timeline semaphore with the specified initial counter value.
  var typeCreateInfo = VkSemaphoreTypeCreateInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_TYPE_CREATE_INFO,
    pNext: nil,
    semaphoreType: VK_SEMAPHORE_TYPE_TIMELINE,
    initialValue: initialValue
  )

  var createInfo = VkSemaphoreCreateInfoExt(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
    pNext: addr typeCreateInfo,
    flags: 0
  )

  var semaphore: VkSemaphore
  let res = vkCreateSemaphore(device, addr createInfo, nil, addr semaphore)
  if res != VK_SUCCESS:
    return err[VkcTimelineSemaphore](ekSemaphoreCreationFailed,
      "vkCreateSemaphore (timeline) failed", vkResult = res)

  ok(VkcTimelineSemaphore(
    handle: semaphore,
    device: device,
    initialValue: initialValue
  ))

proc destroy*(sem: VkcTimelineSemaphore) =
  ## Destroy a timeline semaphore.
  if sem.handle != VK_SEMAPHORE_NULL:
    vkDestroySemaphore(sem.device, sem.handle, nil)
    sem.handle = VK_SEMAPHORE_NULL

proc isValid*(sem: VkcTimelineSemaphore): bool =
  sem.handle != VK_SEMAPHORE_NULL

# Counter value operations

proc getCounterValue*(sem: VkcTimelineSemaphore): NvkResult[uint64] =
  ## Get the current counter value of the timeline semaphore.
  var value: uint64
  let res = vkGetSemaphoreCounterValue(sem.device, sem.handle, addr value)
  if res != VK_SUCCESS:
    return err[uint64](ekSemaphoreQueryFailed,
      "vkGetSemaphoreCounterValue failed", vkResult = res)
  ok(value)

proc signal*(sem: VkcTimelineSemaphore, value: uint64): NvkResult[void] =
  ## Signal the timeline semaphore to a new counter value (from host).
  ## The value must be greater than the current counter value.
  var signalInfo = VkSemaphoreSignalInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_SIGNAL_INFO,
    pNext: nil,
    semaphore: sem.handle,
    value: value
  )

  let res = vkSignalSemaphore(sem.device, addr signalInfo)
  if res != VK_SUCCESS:
    return err[void](ekSemaphoreSignalFailed,
      "vkSignalSemaphore failed", vkResult = res)
  ok()

proc wait*(sem: VkcTimelineSemaphore, value: uint64,
           timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for the timeline semaphore to reach at least the specified value.
  var semHandle = sem.handle
  var waitValue = value

  var waitInfo = VkSemaphoreWaitInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_WAIT_INFO,
    pNext: nil,
    flags: 0,
    semaphoreCount: 1,
    pSemaphores: addr semHandle,
    pValues: addr waitValue
  )

  let res = vkWaitSemaphores(sem.device, addr waitInfo, timeout)
  case res
  of VK_SUCCESS:
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Timeline semaphore wait timed out", vkResult = res)
  else:
    err[void](ekSemaphoreWaitFailed, "vkWaitSemaphores failed", vkResult = res)

# Multiple semaphore operations

proc waitAll*(device: VkDevice, semaphores: openArray[VkcTimelineSemaphore],
              values: openArray[uint64], timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for all timeline semaphores to reach their respective values.
  if semaphores.len == 0:
    return ok()
  if semaphores.len != values.len:
    return err[void](ekSemaphoreWaitFailed, "Semaphores and values count mismatch")

  var handles: seq[VkSemaphore]
  var waitValues: seq[uint64]
  for i, s in semaphores:
    handles.add(s.handle)
    waitValues.add(values[i])

  var waitInfo = VkSemaphoreWaitInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_WAIT_INFO,
    pNext: nil,
    flags: 0,
    semaphoreCount: uint32(handles.len),
    pSemaphores: addr handles[0],
    pValues: addr waitValues[0]
  )

  let res = vkWaitSemaphores(device, addr waitInfo, timeout)
  case res
  of VK_SUCCESS:
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Timeline semaphore wait timed out", vkResult = res)
  else:
    err[void](ekSemaphoreWaitFailed, "vkWaitSemaphores failed", vkResult = res)

proc waitAny*(device: VkDevice, semaphores: openArray[VkcTimelineSemaphore],
              values: openArray[uint64], timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for any timeline semaphore to reach its specified value.
  if semaphores.len == 0:
    return ok()
  if semaphores.len != values.len:
    return err[void](ekSemaphoreWaitFailed, "Semaphores and values count mismatch")

  var handles: seq[VkSemaphore]
  var waitValues: seq[uint64]
  for i, s in semaphores:
    handles.add(s.handle)
    waitValues.add(values[i])

  var waitInfo = VkSemaphoreWaitInfo(
    stype: VK_STRUCTURE_TYPE_SEMAPHORE_WAIT_INFO,
    pNext: nil,
    flags: VK_SEMAPHORE_WAIT_ANY_BIT,
    semaphoreCount: uint32(handles.len),
    pSemaphores: addr handles[0],
    pValues: addr waitValues[0]
  )

  let res = vkWaitSemaphores(device, addr waitInfo, timeout)
  case res
  of VK_SUCCESS:
    ok()
  of VK_TIMEOUT:
    err[void](ekTimeout, "Timeline semaphore wait timed out", vkResult = res)
  else:
    err[void](ekSemaphoreWaitFailed, "vkWaitSemaphores failed", vkResult = res)

# Convenience functions

proc signalNext*(sem: VkcTimelineSemaphore): NvkResult[uint64] =
  ## Get current value, increment by 1, and signal. Returns the new value.
  let curRes = sem.getCounterValue()
  if curRes.isErr:
    return err[uint64](curRes.error)

  let newValue = curRes.get + 1
  let signalRes = sem.signal(newValue)
  if signalRes.isErr:
    return err[uint64](signalRes.error)

  ok(newValue)

proc waitAndSignal*(sem: VkcTimelineSemaphore, waitValue: uint64,
                    signalValue: uint64, timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Wait for the semaphore to reach waitValue, then signal it to signalValue.
  let waitRes = sem.wait(waitValue, timeout)
  if waitRes.isErr:
    return waitRes
  sem.signal(signalValue)

proc hasReached*(sem: VkcTimelineSemaphore, value: uint64): NvkResult[bool] =
  ## Check if the timeline semaphore has reached the specified value without waiting.
  let curRes = sem.getCounterValue()
  if curRes.isErr:
    return err[bool](curRes.error)
  ok(curRes.get >= value)

proc `$`*(sem: VkcTimelineSemaphore): string =
  let valRes = sem.getCounterValue()
  let valStr = if valRes.isOk: $valRes.get else: "?"
  "VkcTimelineSemaphore(value=" & valStr & ", initial=" & $sem.initialValue & ")"
