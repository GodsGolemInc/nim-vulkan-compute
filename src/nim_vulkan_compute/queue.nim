## Vulkan Queue and Submission Management
##
## High-level API for queue operations and command submission.

import ffi/types
import ffi/vulkan
import errors
import command
import sync

type
  VkcQueue* = ref object
    handle*: VkQueue
    device*: VkDevice
    familyIndex*: uint32
    queueIndex*: uint32

  VkcSubmitInfo* = object
    waitSemaphores*: seq[VkcSemaphore]
    waitStageMasks*: seq[uint32]
    commandBuffers*: seq[VkcCommandBuffer]
    signalSemaphores*: seq[VkcSemaphore]

  ## Internal FFI descriptor types
  VkSubmitInfo = object
    stype: cint
    pNext: pointer
    waitSemaphoreCount: uint32
    pWaitSemaphores: ptr VkSemaphore
    pWaitDstStageMask: ptr uint32
    commandBufferCount: uint32
    pCommandBuffers: ptr VkCommandBuffer
    signalSemaphoreCount: uint32
    pSignalSemaphores: ptr VkSemaphore

const
  VK_STRUCTURE_TYPE_SUBMIT_INFO = 4

proc newVkcQueue*(device: VkDevice, familyIndex: uint32, queueIndex: uint32 = 0): VkcQueue =
  ## Get a queue from the device.
  var queue: VkQueue
  vkGetDeviceQueue(device, familyIndex, queueIndex, addr queue)
  VkcQueue(
    handle: queue,
    device: device,
    familyIndex: familyIndex,
    queueIndex: queueIndex
  )

proc isValid*(queue: VkcQueue): bool =
  queue.handle != VK_QUEUE_NULL

proc submit*(queue: VkcQueue, commandBuffers: openArray[VkcCommandBuffer],
             fence: VkcFence = nil): NvkResult[void] =
  ## Submit command buffers to the queue with optional fence signaling.
  if commandBuffers.len == 0:
    return ok()

  var cmdHandles: seq[VkCommandBuffer]
  for cb in commandBuffers:
    cmdHandles.add(cb.handle)

  var submitInfo = VkSubmitInfo(
    stype: VK_STRUCTURE_TYPE_SUBMIT_INFO,
    pNext: nil,
    waitSemaphoreCount: 0,
    pWaitSemaphores: nil,
    pWaitDstStageMask: nil,
    commandBufferCount: uint32(cmdHandles.len),
    pCommandBuffers: addr cmdHandles[0],
    signalSemaphoreCount: 0,
    pSignalSemaphores: nil
  )

  let fenceHandle = if fence != nil: fence.handle else: VK_FENCE_NULL
  let res = vkQueueSubmit(queue.handle, 1, addr submitInfo, fenceHandle)
  if res != VK_SUCCESS:
    return err[void](ekSubmissionFailed, "vkQueueSubmit failed", vkResult = res)

  ok()

proc submitWithSync*(queue: VkcQueue, info: VkcSubmitInfo,
                     fence: VkcFence = nil): NvkResult[void] =
  ## Submit with full synchronization control (wait/signal semaphores).
  var waitSemHandles: seq[VkSemaphore]
  var waitStages: seq[uint32]
  var cmdHandles: seq[VkCommandBuffer]
  var signalSemHandles: seq[VkSemaphore]

  for sem in info.waitSemaphores:
    waitSemHandles.add(sem.handle)
  for stage in info.waitStageMasks:
    waitStages.add(stage)
  for cb in info.commandBuffers:
    cmdHandles.add(cb.handle)
  for sem in info.signalSemaphores:
    signalSemHandles.add(sem.handle)

  var submitInfo = VkSubmitInfo(
    stype: VK_STRUCTURE_TYPE_SUBMIT_INFO,
    pNext: nil,
    waitSemaphoreCount: uint32(waitSemHandles.len),
    pWaitSemaphores: if waitSemHandles.len > 0: addr waitSemHandles[0] else: nil,
    pWaitDstStageMask: if waitStages.len > 0: addr waitStages[0] else: nil,
    commandBufferCount: uint32(cmdHandles.len),
    pCommandBuffers: if cmdHandles.len > 0: addr cmdHandles[0] else: nil,
    signalSemaphoreCount: uint32(signalSemHandles.len),
    pSignalSemaphores: if signalSemHandles.len > 0: addr signalSemHandles[0] else: nil
  )

  let fenceHandle = if fence != nil: fence.handle else: VK_FENCE_NULL
  let res = vkQueueSubmit(queue.handle, 1, addr submitInfo, fenceHandle)
  if res != VK_SUCCESS:
    return err[void](ekSubmissionFailed, "vkQueueSubmit failed", vkResult = res)

  ok()

proc submitOne*(queue: VkcQueue, commandBuffer: VkcCommandBuffer,
                fence: VkcFence = nil): NvkResult[void] =
  ## Submit a single command buffer.
  submit(queue, [commandBuffer], fence)

proc waitIdle*(queue: VkcQueue): NvkResult[void] =
  ## Wait for all operations on this queue to complete.
  let res = vkQueueWaitIdle(queue.handle)
  if res != VK_SUCCESS:
    return err[void](ekSubmissionFailed, "vkQueueWaitIdle failed", vkResult = res)
  ok()

proc submitAndWait*(queue: VkcQueue, commandBuffers: openArray[VkcCommandBuffer]): NvkResult[void] =
  ## Submit command buffers and wait for completion.
  let submitRes = queue.submit(commandBuffers)
  if submitRes.isErr:
    return submitRes
  queue.waitIdle()

proc submitOneAndWait*(queue: VkcQueue, commandBuffer: VkcCommandBuffer): NvkResult[void] =
  ## Submit a single command buffer and wait for completion.
  submitAndWait(queue, [commandBuffer])

proc submitWithFence*(queue: VkcQueue, commandBuffers: openArray[VkcCommandBuffer],
                      fence: VkcFence, timeout: uint64 = VK_MAX_TIMEOUT): NvkResult[void] =
  ## Submit command buffers, signal fence, and wait for it.
  let resetRes = fence.reset()
  if resetRes.isErr:
    return resetRes

  let submitRes = queue.submit(commandBuffers, fence)
  if submitRes.isErr:
    return submitRes

  fence.wait(timeout)

proc `$`*(queue: VkcQueue): string =
  "VkcQueue(family=" & $queue.familyIndex & ", index=" & $queue.queueIndex & ")"

proc `$`*(info: VkcSubmitInfo): string =
  "VkcSubmitInfo(cmds=" & $info.commandBuffers.len &
    ", waitSems=" & $info.waitSemaphores.len &
    ", signalSems=" & $info.signalSemaphores.len & ")"
