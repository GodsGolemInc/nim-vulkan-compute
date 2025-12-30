## Vulkan Compute API FFI Bindings
##
## Low-level bindings to Vulkan API functions for compute.

import types

const
  vkLib* = when defined(windows):
    "vulkan-1.dll"
  elif defined(macosx):
    "libMoltenVK.dylib"
  else:
    "libvulkan.so.1"

# Instance
proc vkCreateInstance*(pCreateInfo: pointer, pAllocator: pointer, pInstance: ptr VkInstance): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyInstance*(instance: VkInstance, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkEnumeratePhysicalDevices*(instance: VkInstance, pPhysicalDeviceCount: ptr uint32, pPhysicalDevices: ptr VkPhysicalDevice): VkResult {.cdecl, dynlib: vkLib, importc.}

# Physical Device
proc vkGetPhysicalDeviceProperties*(physicalDevice: VkPhysicalDevice, pProperties: ptr VkPhysicalDeviceProperties) {.cdecl, dynlib: vkLib, importc.}
proc vkGetPhysicalDeviceMemoryProperties*(physicalDevice: VkPhysicalDevice, pMemoryProperties: ptr VkPhysicalDeviceMemoryProperties) {.cdecl, dynlib: vkLib, importc.}
proc vkGetPhysicalDeviceQueueFamilyProperties*(physicalDevice: VkPhysicalDevice, pQueueFamilyPropertyCount: ptr uint32, pQueueFamilyProperties: ptr VkQueueFamilyProperties) {.cdecl, dynlib: vkLib, importc.}
proc vkGetPhysicalDeviceFeatures*(physicalDevice: VkPhysicalDevice, pFeatures: ptr VkPhysicalDeviceFeatures) {.cdecl, dynlib: vkLib, importc.}

# Device
proc vkCreateDevice*(physicalDevice: VkPhysicalDevice, pCreateInfo: pointer, pAllocator: pointer, pDevice: ptr VkDevice): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyDevice*(device: VkDevice, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkDeviceWaitIdle*(device: VkDevice): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkGetDeviceQueue*(device: VkDevice, queueFamilyIndex: uint32, queueIndex: uint32, pQueue: ptr VkQueue) {.cdecl, dynlib: vkLib, importc.}

# Memory
proc vkAllocateMemory*(device: VkDevice, pAllocateInfo: pointer, pAllocator: pointer, pMemory: ptr VkDeviceMemory): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkFreeMemory*(device: VkDevice, memory: VkDeviceMemory, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkMapMemory*(device: VkDevice, memory: VkDeviceMemory, offset: VkDeviceSize, size: VkDeviceSize, flags: uint32, ppData: ptr pointer): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkUnmapMemory*(device: VkDevice, memory: VkDeviceMemory) {.cdecl, dynlib: vkLib, importc.}

# Buffer
proc vkCreateBuffer*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pBuffer: ptr VkBuffer): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyBuffer*(device: VkDevice, buffer: VkBuffer, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkGetBufferMemoryRequirements*(device: VkDevice, buffer: VkBuffer, pMemoryRequirements: ptr VkMemoryRequirements) {.cdecl, dynlib: vkLib, importc.}
proc vkBindBufferMemory*(device: VkDevice, buffer: VkBuffer, memory: VkDeviceMemory, memoryOffset: VkDeviceSize): VkResult {.cdecl, dynlib: vkLib, importc.}

# Command Pool
proc vkCreateCommandPool*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pCommandPool: ptr VkCommandPool): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyCommandPool*(device: VkDevice, commandPool: VkCommandPool, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkResetCommandPool*(device: VkDevice, commandPool: VkCommandPool, flags: uint32): VkResult {.cdecl, dynlib: vkLib, importc.}

# Command Buffer
proc vkAllocateCommandBuffers*(device: VkDevice, pAllocateInfo: pointer, pCommandBuffers: ptr VkCommandBuffer): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkFreeCommandBuffers*(device: VkDevice, commandPool: VkCommandPool, commandBufferCount: uint32, pCommandBuffers: ptr VkCommandBuffer) {.cdecl, dynlib: vkLib, importc.}
proc vkBeginCommandBuffer*(commandBuffer: VkCommandBuffer, pBeginInfo: pointer): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkEndCommandBuffer*(commandBuffer: VkCommandBuffer): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkResetCommandBuffer*(commandBuffer: VkCommandBuffer, flags: uint32): VkResult {.cdecl, dynlib: vkLib, importc.}

# Queue
proc vkQueueSubmit*(queue: VkQueue, submitCount: uint32, pSubmits: pointer, fence: VkFence): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkQueueWaitIdle*(queue: VkQueue): VkResult {.cdecl, dynlib: vkLib, importc.}

# Descriptor Set
proc vkCreateDescriptorSetLayout*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pSetLayout: ptr VkDescriptorSetLayout): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyDescriptorSetLayout*(device: VkDevice, descriptorSetLayout: VkDescriptorSetLayout, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkCreateDescriptorPool*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pDescriptorPool: ptr VkDescriptorPool): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyDescriptorPool*(device: VkDevice, descriptorPool: VkDescriptorPool, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkResetDescriptorPool*(device: VkDevice, descriptorPool: VkDescriptorPool, flags: uint32): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkAllocateDescriptorSets*(device: VkDevice, pAllocateInfo: pointer, pDescriptorSets: ptr VkDescriptorSet): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkUpdateDescriptorSets*(device: VkDevice, descriptorWriteCount: uint32, pDescriptorWrites: pointer, descriptorCopyCount: uint32, pDescriptorCopies: pointer) {.cdecl, dynlib: vkLib, importc.}

# Pipeline
proc vkCreatePipelineLayout*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pPipelineLayout: ptr VkPipelineLayout): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyPipelineLayout*(device: VkDevice, pipelineLayout: VkPipelineLayout, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkCreateComputePipelines*(device: VkDevice, pipelineCache: VkPipelineCache, createInfoCount: uint32, pCreateInfos: pointer, pAllocator: pointer, pPipelines: ptr VkPipeline): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyPipeline*(device: VkDevice, pipeline: VkPipeline, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}

# Shader
proc vkCreateShaderModule*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pShaderModule: ptr VkShaderModule): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyShaderModule*(device: VkDevice, shaderModule: VkShaderModule, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}

# Compute commands
proc vkCmdBindPipeline*(commandBuffer: VkCommandBuffer, pipelineBindPoint: VkPipelineBindPoint, pipeline: VkPipeline) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdBindDescriptorSets*(commandBuffer: VkCommandBuffer, pipelineBindPoint: VkPipelineBindPoint, layout: VkPipelineLayout, firstSet: uint32, descriptorSetCount: uint32, pDescriptorSets: ptr VkDescriptorSet, dynamicOffsetCount: uint32, pDynamicOffsets: ptr uint32) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdPushConstants*(commandBuffer: VkCommandBuffer, layout: VkPipelineLayout, stageFlags: uint32, offset: uint32, size: uint32, pValues: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdDispatch*(commandBuffer: VkCommandBuffer, groupCountX: uint32, groupCountY: uint32, groupCountZ: uint32) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdDispatchIndirect*(commandBuffer: VkCommandBuffer, buffer: VkBuffer, offset: VkDeviceSize) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdCopyBuffer*(commandBuffer: VkCommandBuffer, srcBuffer: VkBuffer, dstBuffer: VkBuffer, regionCount: uint32, pRegions: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdFillBuffer*(commandBuffer: VkCommandBuffer, dstBuffer: VkBuffer, dstOffset: VkDeviceSize, size: VkDeviceSize, data: uint32) {.cdecl, dynlib: vkLib, importc.}
proc vkCmdPipelineBarrier*(commandBuffer: VkCommandBuffer, srcStageMask: uint32, dstStageMask: uint32, dependencyFlags: uint32, memoryBarrierCount: uint32, pMemoryBarriers: pointer, bufferMemoryBarrierCount: uint32, pBufferMemoryBarriers: pointer, imageMemoryBarrierCount: uint32, pImageMemoryBarriers: pointer) {.cdecl, dynlib: vkLib, importc.}

# Fence
proc vkCreateFence*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pFence: ptr VkFence): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroyFence*(device: VkDevice, fence: VkFence, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}
proc vkWaitForFences*(device: VkDevice, fenceCount: uint32, pFences: ptr VkFence, waitAll: VkBool32, timeout: uint64): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkResetFences*(device: VkDevice, fenceCount: uint32, pFences: ptr VkFence): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkGetFenceStatus*(device: VkDevice, fence: VkFence): VkResult {.cdecl, dynlib: vkLib, importc.}

# Semaphore
proc vkCreateSemaphore*(device: VkDevice, pCreateInfo: pointer, pAllocator: pointer, pSemaphore: ptr VkSemaphore): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkDestroySemaphore*(device: VkDevice, semaphore: VkSemaphore, pAllocator: pointer) {.cdecl, dynlib: vkLib, importc.}

# Timeline Semaphore (VK_KHR_timeline_semaphore / Vulkan 1.2 core)
proc vkGetSemaphoreCounterValue*(device: VkDevice, semaphore: VkSemaphore, pValue: ptr uint64): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkWaitSemaphores*(device: VkDevice, pWaitInfo: pointer, timeout: uint64): VkResult {.cdecl, dynlib: vkLib, importc.}
proc vkSignalSemaphore*(device: VkDevice, pSignalInfo: pointer): VkResult {.cdecl, dynlib: vkLib, importc.}
