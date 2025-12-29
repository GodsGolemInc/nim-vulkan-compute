## Vulkan Command Pool and Command Buffer Management
##
## High-level API for Vulkan command recording and submission.

import ffi/types
import ffi/vulkan
import errors

type
  VkcCommandPoolFlags* = enum
    cpfTransient = 0x01          ## Buffers are short-lived
    cpfResetCommandBuffer = 0x02 ## Buffers can be reset individually

  VkcCommandBufferLevel* = enum
    cblPrimary = 0
    cblSecondary = 1

  VkcCommandBufferUsage* = enum
    cbuOneTimeSubmit = 0x01
    cbuRenderPassContinue = 0x02
    cbuSimultaneousUse = 0x04

  VkcCommandPool* = ref object
    handle*: VkCommandPool
    device*: VkDevice
    queueFamilyIndex*: uint32
    flags*: uint32

  VkcCommandBuffer* = ref object
    handle*: VkCommandBuffer
    pool*: VkcCommandPool
    level*: VkcCommandBufferLevel
    recording*: bool

  VkcBufferCopyRegion* = object
    srcOffset*: VkDeviceSize
    dstOffset*: VkDeviceSize
    size*: VkDeviceSize

  VkcMemoryBarrier* = object
    srcAccessMask*: uint32
    dstAccessMask*: uint32

  VkcBufferMemoryBarrier* = object
    srcAccessMask*: uint32
    dstAccessMask*: uint32
    buffer*: VkBuffer
    offset*: VkDeviceSize
    size*: VkDeviceSize

  VkCommandPoolCreateInfo = object
    stype: cint
    pNext: pointer
    flags: uint32
    queueFamilyIndex: uint32

  VkCommandBufferAllocateInfo = object
    stype: cint
    pNext: pointer
    commandPool: VkCommandPool
    level: VkCommandBufferLevel
    commandBufferCount: uint32

  VkCommandBufferBeginInfo = object
    stype: cint
    pNext: pointer
    flags: uint32
    pInheritanceInfo: pointer

  VkBufferCopy = object
    srcOffset: VkDeviceSize
    dstOffset: VkDeviceSize
    size: VkDeviceSize

  VkMemoryBarrier = object
    stype: cint
    pNext: pointer
    srcAccessMask: uint32
    dstAccessMask: uint32

  VkBufferMemoryBarrier = object
    stype: cint
    pNext: pointer
    srcAccessMask: uint32
    dstAccessMask: uint32
    srcQueueFamilyIndex: uint32
    dstQueueFamilyIndex: uint32
    buffer: VkBuffer
    offset: VkDeviceSize
    size: VkDeviceSize

const
  VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO = 39
  VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO = 40
  VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO = 42
  VK_STRUCTURE_TYPE_MEMORY_BARRIER = 46
  VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER = 44
  VK_QUEUE_FAMILY_IGNORED = 0xFFFFFFFF'u32

proc newVkcCommandPool*(device: VkDevice, queueFamilyIndex: uint32,
                        flags: set[VkcCommandPoolFlags] = {}): NvkResult[VkcCommandPool] =
  ## Create a new command pool.
  var flagBits: uint32 = 0
  if cpfTransient in flags: flagBits = flagBits or 0x01
  if cpfResetCommandBuffer in flags: flagBits = flagBits or 0x02

  var createInfo = VkCommandPoolCreateInfo(
    stype: VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
    pNext: nil,
    flags: flagBits,
    queueFamilyIndex: queueFamilyIndex
  )

  var pool: VkCommandPool
  let res = vkCreateCommandPool(device, addr createInfo, nil, addr pool)
  if res != VK_SUCCESS:
    return err[VkcCommandPool](ekCommandPoolCreationFailed,
      "vkCreateCommandPool failed", vkResult = res)

  ok(VkcCommandPool(
    handle: pool,
    device: device,
    queueFamilyIndex: queueFamilyIndex,
    flags: flagBits
  ))

proc destroy*(pool: VkcCommandPool) =
  ## Destroy a command pool.
  if pool.handle != VK_COMMAND_POOL_NULL:
    vkDestroyCommandPool(pool.device, pool.handle, nil)
    pool.handle = VK_COMMAND_POOL_NULL

proc reset*(pool: VkcCommandPool, releaseResources: bool = false): NvkResult[void] =
  ## Reset a command pool.
  let flags: uint32 = if releaseResources: 0x01 else: 0  # VK_COMMAND_POOL_RESET_RELEASE_RESOURCES_BIT
  let res = vkResetCommandPool(pool.device, pool.handle, flags)
  if res != VK_SUCCESS:
    return err[void](ekCommandPoolResetFailed,
      "vkResetCommandPool failed", vkResult = res)
  ok()

proc isValid*(pool: VkcCommandPool): bool =
  pool.handle != VK_COMMAND_POOL_NULL

proc allocateCommandBuffer*(pool: VkcCommandPool,
                            level: VkcCommandBufferLevel = cblPrimary): NvkResult[VkcCommandBuffer] =
  ## Allocate a single command buffer.
  var allocInfo = VkCommandBufferAllocateInfo(
    stype: VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
    pNext: nil,
    commandPool: pool.handle,
    level: VkCommandBufferLevel(level.ord),
    commandBufferCount: 1
  )

  var cmdBuffer: VkCommandBuffer
  let res = vkAllocateCommandBuffers(pool.device, addr allocInfo, addr cmdBuffer)
  if res != VK_SUCCESS:
    return err[VkcCommandBuffer](ekCommandBufferAllocationFailed,
      "vkAllocateCommandBuffers failed", vkResult = res)

  ok(VkcCommandBuffer(
    handle: cmdBuffer,
    pool: pool,
    level: level,
    recording: false
  ))

proc allocateCommandBuffers*(pool: VkcCommandPool, count: int,
                             level: VkcCommandBufferLevel = cblPrimary): NvkResult[seq[VkcCommandBuffer]] =
  ## Allocate multiple command buffers.
  if count <= 0:
    return err[seq[VkcCommandBuffer]](ekInvalidSize, "Count must be > 0")

  var allocInfo = VkCommandBufferAllocateInfo(
    stype: VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,
    pNext: nil,
    commandPool: pool.handle,
    level: VkCommandBufferLevel(level.ord),
    commandBufferCount: uint32(count)
  )

  var cmdBuffers = newSeq[VkCommandBuffer](count)
  let res = vkAllocateCommandBuffers(pool.device, addr allocInfo, addr cmdBuffers[0])
  if res != VK_SUCCESS:
    return err[seq[VkcCommandBuffer]](ekCommandBufferAllocationFailed,
      "vkAllocateCommandBuffers failed", vkResult = res)

  var result: seq[VkcCommandBuffer] = @[]
  for h in cmdBuffers:
    result.add(VkcCommandBuffer(
      handle: h,
      pool: pool,
      level: level,
      recording: false
    ))
  ok(result)

proc free*(cmdBuffer: VkcCommandBuffer) =
  ## Free a command buffer back to its pool.
  if cmdBuffer.handle != VK_COMMAND_BUFFER_NULL:
    var handle = cmdBuffer.handle
    vkFreeCommandBuffers(cmdBuffer.pool.device, cmdBuffer.pool.handle, 1, addr handle)
    cmdBuffer.handle = VK_COMMAND_BUFFER_NULL

proc isValid*(cmdBuffer: VkcCommandBuffer): bool =
  cmdBuffer.handle != VK_COMMAND_BUFFER_NULL

proc beginRecording*(cmdBuffer: VkcCommandBuffer,
                     usage: set[VkcCommandBufferUsage] = {}): NvkResult[void] =
  ## Begin recording commands.
  var usageBits: uint32 = 0
  if cbuOneTimeSubmit in usage: usageBits = usageBits or 0x01
  if cbuRenderPassContinue in usage: usageBits = usageBits or 0x02
  if cbuSimultaneousUse in usage: usageBits = usageBits or 0x04

  var beginInfo = VkCommandBufferBeginInfo(
    stype: VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO,
    pNext: nil,
    flags: usageBits,
    pInheritanceInfo: nil
  )

  let res = vkBeginCommandBuffer(cmdBuffer.handle, addr beginInfo)
  if res != VK_SUCCESS:
    return err[void](ekCommandBufferBeginFailed,
      "vkBeginCommandBuffer failed", vkResult = res)

  cmdBuffer.recording = true
  ok()

proc endRecording*(cmdBuffer: VkcCommandBuffer): NvkResult[void] =
  ## End recording commands.
  let res = vkEndCommandBuffer(cmdBuffer.handle)
  if res != VK_SUCCESS:
    return err[void](ekCommandBufferEndFailed,
      "vkEndCommandBuffer failed", vkResult = res)

  cmdBuffer.recording = false
  ok()

proc reset*(cmdBuffer: VkcCommandBuffer, releaseResources: bool = false): NvkResult[void] =
  ## Reset a command buffer.
  let flags: uint32 = if releaseResources: 0x01 else: 0
  let res = vkResetCommandBuffer(cmdBuffer.handle, flags)
  if res != VK_SUCCESS:
    return err[void](ekCommandBufferFailed,
      "vkResetCommandBuffer failed", vkResult = res)
  cmdBuffer.recording = false
  ok()

proc isRecording*(cmdBuffer: VkcCommandBuffer): bool =
  cmdBuffer.recording

# Command recording procs

proc cmdBindPipeline*(cmdBuffer: VkcCommandBuffer, pipeline: VkPipeline) =
  ## Bind a compute pipeline.
  vkCmdBindPipeline(cmdBuffer.handle, VK_PIPELINE_BIND_POINT_COMPUTE, pipeline)

proc cmdBindDescriptorSets*(cmdBuffer: VkcCommandBuffer, layout: VkPipelineLayout,
                            descriptorSets: openArray[VkDescriptorSet],
                            firstSet: uint32 = 0) =
  ## Bind descriptor sets.
  if descriptorSets.len == 0:
    return
  var sets = @descriptorSets
  vkCmdBindDescriptorSets(cmdBuffer.handle, VK_PIPELINE_BIND_POINT_COMPUTE, layout,
                          firstSet, uint32(sets.len), addr sets[0], 0, nil)

proc cmdPushConstants*[T](cmdBuffer: VkcCommandBuffer, layout: VkPipelineLayout,
                          data: T, offset: uint32 = 0) =
  ## Push constants to the pipeline.
  vkCmdPushConstants(cmdBuffer.handle, layout,
                     uint32(VK_SHADER_STAGE_COMPUTE_BIT),
                     offset, uint32(sizeof(T)), addr data)

proc cmdDispatch*(cmdBuffer: VkcCommandBuffer,
                  groupCountX: uint32, groupCountY: uint32 = 1, groupCountZ: uint32 = 1) =
  ## Dispatch compute work.
  vkCmdDispatch(cmdBuffer.handle, groupCountX, groupCountY, groupCountZ)

proc cmdDispatchIndirect*(cmdBuffer: VkcCommandBuffer, buffer: VkBuffer, offset: VkDeviceSize = 0) =
  ## Dispatch compute work indirectly.
  vkCmdDispatchIndirect(cmdBuffer.handle, buffer, offset)

proc cmdCopyBuffer*(cmdBuffer: VkcCommandBuffer, srcBuffer: VkBuffer, dstBuffer: VkBuffer,
                    regions: openArray[VkcBufferCopyRegion]) =
  ## Copy data between buffers.
  if regions.len == 0:
    return
  var vkRegions = newSeq[VkBufferCopy](regions.len)
  for i, r in regions:
    vkRegions[i] = VkBufferCopy(srcOffset: r.srcOffset, dstOffset: r.dstOffset, size: r.size)
  vkCmdCopyBuffer(cmdBuffer.handle, srcBuffer, dstBuffer, uint32(vkRegions.len), addr vkRegions[0])

proc cmdCopyBufferSimple*(cmdBuffer: VkcCommandBuffer, srcBuffer: VkBuffer, dstBuffer: VkBuffer,
                          size: VkDeviceSize, srcOffset: VkDeviceSize = 0, dstOffset: VkDeviceSize = 0) =
  ## Copy data between buffers (simplified).
  var region = VkBufferCopy(srcOffset: srcOffset, dstOffset: dstOffset, size: size)
  vkCmdCopyBuffer(cmdBuffer.handle, srcBuffer, dstBuffer, 1, addr region)

proc cmdFillBuffer*(cmdBuffer: VkcCommandBuffer, buffer: VkBuffer, data: uint32,
                    offset: VkDeviceSize = 0, size: VkDeviceSize = VK_WHOLE_SIZE) =
  ## Fill a buffer with a 32-bit value.
  vkCmdFillBuffer(cmdBuffer.handle, buffer, offset, size, data)

proc cmdPipelineBarrier*(cmdBuffer: VkcCommandBuffer,
                         srcStageMask: uint32, dstStageMask: uint32,
                         memoryBarriers: openArray[VkcMemoryBarrier] = [],
                         bufferBarriers: openArray[VkcBufferMemoryBarrier] = []) =
  ## Insert a pipeline barrier.
  var vkMemBarriers: seq[VkMemoryBarrier] = @[]
  for mb in memoryBarriers:
    vkMemBarriers.add(VkMemoryBarrier(
      stype: VK_STRUCTURE_TYPE_MEMORY_BARRIER,
      pNext: nil,
      srcAccessMask: mb.srcAccessMask,
      dstAccessMask: mb.dstAccessMask
    ))

  var vkBufBarriers: seq[VkBufferMemoryBarrier] = @[]
  for bb in bufferBarriers:
    vkBufBarriers.add(VkBufferMemoryBarrier(
      stype: VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER,
      pNext: nil,
      srcAccessMask: bb.srcAccessMask,
      dstAccessMask: bb.dstAccessMask,
      srcQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
      dstQueueFamilyIndex: VK_QUEUE_FAMILY_IGNORED,
      buffer: bb.buffer,
      offset: bb.offset,
      size: bb.size
    ))

  let memPtr = if vkMemBarriers.len > 0: addr vkMemBarriers[0] else: nil
  let bufPtr = if vkBufBarriers.len > 0: addr vkBufBarriers[0] else: nil

  vkCmdPipelineBarrier(cmdBuffer.handle, srcStageMask, dstStageMask, 0,
                       uint32(vkMemBarriers.len), memPtr,
                       uint32(vkBufBarriers.len), bufPtr,
                       0, nil)

proc cmdComputeToTransferBarrier*(cmdBuffer: VkcCommandBuffer) =
  ## Insert a barrier from compute to transfer.
  let barrier = VkcMemoryBarrier(
    srcAccessMask: uint32(VK_ACCESS_SHADER_WRITE_BIT),
    dstAccessMask: uint32(VK_ACCESS_TRANSFER_READ_BIT)
  )
  cmdBuffer.cmdPipelineBarrier(
    uint32(VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT),
    uint32(VK_PIPELINE_STAGE_TRANSFER_BIT),
    [barrier]
  )

proc cmdTransferToComputeBarrier*(cmdBuffer: VkcCommandBuffer) =
  ## Insert a barrier from transfer to compute.
  let barrier = VkcMemoryBarrier(
    srcAccessMask: uint32(VK_ACCESS_TRANSFER_WRITE_BIT),
    dstAccessMask: uint32(VK_ACCESS_SHADER_READ_BIT)
  )
  cmdBuffer.cmdPipelineBarrier(
    uint32(VK_PIPELINE_STAGE_TRANSFER_BIT),
    uint32(VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT),
    [barrier]
  )

proc `$`*(pool: VkcCommandPool): string =
  "VkcCommandPool(queueFamily=" & $pool.queueFamilyIndex & ")"

proc `$`*(cmdBuffer: VkcCommandBuffer): string =
  "VkcCommandBuffer(level=" & $cmdBuffer.level & ", recording=" & $cmdBuffer.recording & ")"
