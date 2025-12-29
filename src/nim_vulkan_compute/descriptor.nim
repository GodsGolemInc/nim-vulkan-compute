## Vulkan Descriptor Management
##
## High-level API for Vulkan descriptor pools and sets.

import ffi/types
import ffi/vulkan
import errors
import device
import buffer

type
  VkcDescriptorType* = enum
    vdtSampler = 0
    vdtCombinedImageSampler = 1
    vdtSampledImage = 2
    vdtStorageImage = 3
    vdtUniformTexelBuffer = 4
    vdtStorageTexelBuffer = 5
    vdtUniformBuffer = 6
    vdtStorageBuffer = 7
    vdtUniformBufferDynamic = 8
    vdtStorageBufferDynamic = 9

  VkcDescriptorPoolSize* = object
    descType*: VkcDescriptorType
    count*: uint32

  VkcDescriptorPool* = ref object
    device*: VkcDevice
    handle*: VkDescriptorPool
    maxSets*: uint32

  VkcDescriptorSet* = ref object
    pool*: VkcDescriptorPool
    layout*: VkDescriptorSetLayout
    handle*: VkDescriptorSet

  VkcDescriptorBufferInfo = object
    buffer: VkBuffer
    offset: VkDeviceSize
    range: VkDeviceSize

  VkcWriteDescriptorSet = object
    sType: uint32
    pNext: pointer
    dstSet: VkDescriptorSet
    dstBinding: uint32
    dstArrayElement: uint32
    descriptorCount: uint32
    descriptorType: VkDescriptorType
    pImageInfo: pointer
    pBufferInfo: pointer
    pTexelBufferView: pointer

  VkcDescriptorPoolCreateInfo = object
    sType: uint32
    pNext: pointer
    flags: uint32
    maxSets: uint32
    poolSizeCount: uint32
    pPoolSizes: pointer

  VkcDescriptorPoolSizeInternal = object
    descType: VkDescriptorType
    descriptorCount: uint32

  VkcDescriptorSetAllocateInfo = object
    sType: uint32
    pNext: pointer
    descriptorPool: VkDescriptorPool
    descriptorSetCount: uint32
    pSetLayouts: ptr VkDescriptorSetLayout

# Structure types
const
  VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO = 33'u32
  VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO = 34'u32
  VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET = 35'u32

proc newDescriptorPool*(dev: VkcDevice, maxSets: uint32,
                        poolSizes: openArray[VkcDescriptorPoolSize]): NvkResult[VkcDescriptorPool] =
  ## Create a new descriptor pool.
  if poolSizes.len == 0:
    return err[VkcDescriptorPool](ekInvalidSize, "No pool sizes specified")

  # Convert pool sizes
  var sizes: seq[VkcDescriptorPoolSizeInternal]
  for ps in poolSizes:
    sizes.add(VkcDescriptorPoolSizeInternal(
      descType: VkDescriptorType(ps.descType.ord),
      descriptorCount: ps.count
    ))

  var createInfo = VkcDescriptorPoolCreateInfo(
    sType: VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO,
    pNext: nil,
    flags: 0,
    maxSets: maxSets,
    poolSizeCount: sizes.len.uint32,
    pPoolSizes: addr sizes[0]
  )

  var pool: VkDescriptorPool
  let res = vkCreateDescriptorPool(dev.handle, addr createInfo, nil, addr pool)
  if res != VK_SUCCESS:
    return err[VkcDescriptorPool](ekDescriptorPoolCreationFailed,
      "vkCreateDescriptorPool failed", vkResult = res)

  ok(VkcDescriptorPool(device: dev, handle: pool, maxSets: maxSets))

proc destroy*(pool: VkcDescriptorPool) =
  ## Destroy a descriptor pool.
  if pool.handle != VkDescriptorPool(0):
    vkDestroyDescriptorPool(pool.device.handle, pool.handle, nil)
    pool.handle = VkDescriptorPool(0)

proc reset*(pool: VkcDescriptorPool): NvkResult[void] =
  ## Reset a descriptor pool, freeing all allocated sets.
  let res = vkResetDescriptorPool(pool.device.handle, pool.handle, 0)
  if res != VK_SUCCESS:
    return err[void](ekDescriptorPoolResetFailed,
      "vkResetDescriptorPool failed", vkResult = res)
  ok()

proc allocateSet*(pool: VkcDescriptorPool,
                  layout: VkDescriptorSetLayout): NvkResult[VkcDescriptorSet] =
  ## Allocate a single descriptor set from the pool.
  var layoutHandle = layout
  var allocInfo = VkcDescriptorSetAllocateInfo(
    sType: VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO,
    pNext: nil,
    descriptorPool: pool.handle,
    descriptorSetCount: 1,
    pSetLayouts: addr layoutHandle
  )

  var descSet: VkDescriptorSet
  let res = vkAllocateDescriptorSets(pool.device.handle, addr allocInfo, addr descSet)
  if res != VK_SUCCESS:
    return err[VkcDescriptorSet](ekDescriptorSetAllocationFailed,
      "vkAllocateDescriptorSets failed", vkResult = res)

  ok(VkcDescriptorSet(pool: pool, layout: layout, handle: descSet))

proc allocateSets*(pool: VkcDescriptorPool,
                   layouts: openArray[VkDescriptorSetLayout]): NvkResult[seq[VkcDescriptorSet]] =
  ## Allocate multiple descriptor sets from the pool.
  if layouts.len == 0:
    return ok(newSeq[VkcDescriptorSet]())

  var layoutHandles = @layouts
  var allocInfo = VkcDescriptorSetAllocateInfo(
    sType: VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO,
    pNext: nil,
    descriptorPool: pool.handle,
    descriptorSetCount: layouts.len.uint32,
    pSetLayouts: addr layoutHandles[0]
  )

  var descSets = newSeq[VkDescriptorSet](layouts.len)
  let res = vkAllocateDescriptorSets(pool.device.handle, addr allocInfo, addr descSets[0])
  if res != VK_SUCCESS:
    return err[seq[VkcDescriptorSet]](ekDescriptorSetAllocationFailed,
      "vkAllocateDescriptorSets failed", vkResult = res)

  var result: seq[VkcDescriptorSet]
  for i, handle in descSets:
    result.add(VkcDescriptorSet(pool: pool, layout: layouts[i], handle: handle))
  ok(result)

proc updateStorageBuffer*(descSet: VkcDescriptorSet, binding: uint32,
                          buffer: VkcBuffer, offset: uint64 = 0,
                          size: uint64 = VK_WHOLE_SIZE) =
  ## Update a descriptor set binding with a storage buffer.
  var bufferInfo = VkcDescriptorBufferInfo(
    buffer: buffer.handle,
    offset: offset,
    range: if size == VK_WHOLE_SIZE: buffer.size else: size
  )

  var writeInfo = VkcWriteDescriptorSet(
    sType: VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
    pNext: nil,
    dstSet: descSet.handle,
    dstBinding: binding,
    dstArrayElement: 0,
    descriptorCount: 1,
    descriptorType: VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
    pImageInfo: nil,
    pBufferInfo: addr bufferInfo,
    pTexelBufferView: nil
  )

  vkUpdateDescriptorSets(descSet.pool.device.handle, 1, addr writeInfo, 0, nil)

proc updateUniformBuffer*(descSet: VkcDescriptorSet, binding: uint32,
                          buffer: VkcBuffer, offset: uint64 = 0,
                          size: uint64 = VK_WHOLE_SIZE) =
  ## Update a descriptor set binding with a uniform buffer.
  var bufferInfo = VkcDescriptorBufferInfo(
    buffer: buffer.handle,
    offset: offset,
    range: if size == VK_WHOLE_SIZE: buffer.size else: size
  )

  var writeInfo = VkcWriteDescriptorSet(
    sType: VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
    pNext: nil,
    dstSet: descSet.handle,
    dstBinding: binding,
    dstArrayElement: 0,
    descriptorCount: 1,
    descriptorType: VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER,
    pImageInfo: nil,
    pBufferInfo: addr bufferInfo,
    pTexelBufferView: nil
  )

  vkUpdateDescriptorSets(descSet.pool.device.handle, 1, addr writeInfo, 0, nil)

proc isValid*(pool: VkcDescriptorPool): bool =
  pool.handle != VkDescriptorPool(0)

proc isValid*(descSet: VkcDescriptorSet): bool =
  descSet.handle != VkDescriptorSet(0)

proc `$`*(pool: VkcDescriptorPool): string =
  "VkcDescriptorPool(maxSets=" & $pool.maxSets & ")"

proc `$`*(descSet: VkcDescriptorSet): string =
  "VkcDescriptorSet()"
