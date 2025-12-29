# nim-vulkan-compute Implementation Tasks

## Version Strategy

- `v0.0.x`: Development versions (incremental feature additions)
- `v0.1.0`: Production-ready release

## v0.0.1 - FFI Types & Error Handling

### Tasks

- [ ] Create `src/nim_vulkan_compute/ffi/types.nim`
  - [ ] Define `VkInstance`, `VkPhysicalDevice`, `VkDevice` handles
  - [ ] Define `VkQueue`, `VkCommandPool`, `VkCommandBuffer` handles
  - [ ] Define `VkBuffer`, `VkDeviceMemory` handles
  - [ ] Define `VkShaderModule`, `VkPipeline`, `VkPipelineLayout` handles
  - [ ] Define `VkDescriptorSetLayout`, `VkDescriptorPool`, `VkDescriptorSet` handles
  - [ ] Define `VkFence`, `VkSemaphore` handles
  - [ ] Define `VkResult` enum with all Vulkan error codes
  - [ ] Define `VkStructureType` enum
  - [ ] Define `VkBool32`, `VkDeviceSize`
  - [ ] Define all required structures (CreateInfo, etc.)

- [ ] Create `src/nim_vulkan_compute/errors.nim`
  - [ ] Define `NvkErrorKind` enum
  - [ ] Define `NvkError` object
  - [ ] Define `NvkResult[T]` Result type
  - [ ] Implement converters and utilities

- [ ] Create `tests/test_types.nim`
- [ ] Create `src/nim_vulkan_compute.nim` (main entry)

### Acceptance Criteria

- All types compile without errors
- Error handling works correctly

---

## v0.0.2 - FFI Bindings (Instance & Device)

### Tasks

- [ ] Create `src/nim_vulkan_compute/ffi/vulkan.nim`
  - [ ] Bind `vkCreateInstance`
  - [ ] Bind `vkDestroyInstance`
  - [ ] Bind `vkEnumeratePhysicalDevices`
  - [ ] Bind `vkGetPhysicalDeviceProperties`
  - [ ] Bind `vkGetPhysicalDeviceFeatures`
  - [ ] Bind `vkGetPhysicalDeviceQueueFamilyProperties`
  - [ ] Bind `vkGetPhysicalDeviceMemoryProperties`
  - [ ] Bind `vkCreateDevice`
  - [ ] Bind `vkDestroyDevice`
  - [ ] Bind `vkGetDeviceQueue`
  - [ ] Bind `vkDeviceWaitIdle`
  - [ ] Bind `vkQueueWaitIdle`

- [ ] Create `src/nim_vulkan_compute/instance.nim`
  - [ ] Define `VkcInstance` ref object
  - [ ] Implement `newVkcInstance(appName, enableValidation)`
  - [ ] Implement `destroy(instance)`
  - [ ] Implement validation layer setup (optional)

- [ ] Create `src/nim_vulkan_compute/device.nim`
  - [ ] Define `VkcPhysicalDevice` ref object
  - [ ] Define `VkcPhysicalDeviceInfo` object
  - [ ] Define `VkcQueueFamily` object
  - [ ] Define `VkcDevice` ref object
  - [ ] Define `VkcQueue` object
  - [ ] Implement `enumeratePhysicalDevices`
  - [ ] Implement `selectBestComputeDevice`
  - [ ] Implement `newVkcDevice`

- [ ] Create `tests/test_instance.nim`
- [ ] Create `tests/test_device.nim`

### Acceptance Criteria

- Vulkan instance creation works
- Physical device enumeration works
- Compute queue selection works

---

## v0.0.3 - Memory & Buffer Management

### Tasks

- [ ] Add to `ffi/vulkan.nim`
  - [ ] Bind `vkAllocateMemory`
  - [ ] Bind `vkFreeMemory`
  - [ ] Bind `vkMapMemory`
  - [ ] Bind `vkUnmapMemory`
  - [ ] Bind `vkFlushMappedMemoryRanges`
  - [ ] Bind `vkInvalidateMappedMemoryRanges`
  - [ ] Bind `vkCreateBuffer`
  - [ ] Bind `vkDestroyBuffer`
  - [ ] Bind `vkGetBufferMemoryRequirements`
  - [ ] Bind `vkBindBufferMemory`

- [ ] Create `src/nim_vulkan_compute/buffer.nim`
  - [ ] Define `VkcBuffer` ref object
  - [ ] Define `VkcBufferUsage` enum
  - [ ] Define `VkcMemoryType` enum
  - [ ] Define `VkcStagingBuffer` ref object
  - [ ] Implement `newBuffer(dev, size, usage, memType)`
  - [ ] Implement `destroy(buffer)`
  - [ ] Implement `newStagingBuffer`
  - [ ] Implement `map`, `unmap`, `flush`, `invalidate`
  - [ ] Implement `uploadImmediate`, `downloadImmediate`

- [ ] Create `tests/test_buffer.nim`

### Acceptance Criteria

- Buffer allocation works
- Memory mapping works
- Staging buffer transfers work

---

## v0.0.4 - Shader & Pipeline

### Tasks

- [ ] Add to `ffi/vulkan.nim`
  - [ ] Bind `vkCreateShaderModule`
  - [ ] Bind `vkDestroyShaderModule`
  - [ ] Bind `vkCreateDescriptorSetLayout`
  - [ ] Bind `vkDestroyDescriptorSetLayout`
  - [ ] Bind `vkCreatePipelineLayout`
  - [ ] Bind `vkDestroyPipelineLayout`
  - [ ] Bind `vkCreateComputePipelines`
  - [ ] Bind `vkDestroyPipeline`
  - [ ] Bind `vkCreatePipelineCache` (optional)

- [ ] Create `src/nim_vulkan_compute/shader.nim`
  - [ ] Define `VkcShaderModule` ref object
  - [ ] Implement `newShaderModule(dev, spirv, entryPoint)`
  - [ ] Implement `newShaderModule(dev, spirvBytes)`
  - [ ] Implement `destroy(shader)`

- [ ] Create `src/nim_vulkan_compute/pipeline.nim`
  - [ ] Define `VkcDescriptorSetLayout` ref object
  - [ ] Define `VkcDescriptorBinding` object
  - [ ] Define `VkcPipelineLayout` ref object
  - [ ] Define `VkcPushConstantRange` object
  - [ ] Define `VkcComputePipeline` ref object
  - [ ] Define `VkcSpecializationInfo` object
  - [ ] Implement layout and pipeline creation

- [ ] Create `tests/test_shader.nim`
- [ ] Create `tests/test_pipeline.nim`

### Acceptance Criteria

- SPIR-V shaders load correctly
- Compute pipelines create successfully
- Push constants work

---

## v0.0.5 - Descriptor Management

### Tasks

- [ ] Add to `ffi/vulkan.nim`
  - [ ] Bind `vkCreateDescriptorPool`
  - [ ] Bind `vkDestroyDescriptorPool`
  - [ ] Bind `vkResetDescriptorPool`
  - [ ] Bind `vkAllocateDescriptorSets`
  - [ ] Bind `vkUpdateDescriptorSets`

- [ ] Create `src/nim_vulkan_compute/descriptor.nim`
  - [ ] Define `VkcDescriptorPool` ref object
  - [ ] Define `VkcDescriptorSet` ref object
  - [ ] Define `VkcDescriptorType` enum
  - [ ] Define `VkcDescriptorWrite` object
  - [ ] Implement pool creation/destruction/reset
  - [ ] Implement set allocation
  - [ ] Implement `updateStorageBuffer`, `updateUniformBuffer`
  - [ ] Implement `updateDescriptors`

- [ ] Create `tests/test_descriptor.nim`

### Acceptance Criteria

- Descriptor pools work
- Descriptor sets allocate correctly
- Buffer bindings update correctly

---

## v0.0.6 - Command Recording & Submission

### Tasks

- [ ] Add to `ffi/vulkan.nim`
  - [ ] Bind `vkCreateCommandPool`
  - [ ] Bind `vkDestroyCommandPool`
  - [ ] Bind `vkResetCommandPool`
  - [ ] Bind `vkAllocateCommandBuffers`
  - [ ] Bind `vkBeginCommandBuffer`
  - [ ] Bind `vkEndCommandBuffer`
  - [ ] Bind `vkCmdBindPipeline`
  - [ ] Bind `vkCmdBindDescriptorSets`
  - [ ] Bind `vkCmdPushConstants`
  - [ ] Bind `vkCmdDispatch`
  - [ ] Bind `vkCmdDispatchIndirect`
  - [ ] Bind `vkCmdCopyBuffer`
  - [ ] Bind `vkCmdFillBuffer`
  - [ ] Bind `vkCmdPipelineBarrier`

- [ ] Create `src/nim_vulkan_compute/command.nim`
  - [ ] Define `VkcCommandPool` ref object
  - [ ] Define `VkcCommandBuffer` ref object
  - [ ] Define `VkcCommandBufferLevel` enum
  - [ ] Define `VkcCommandBufferUsage` enum
  - [ ] Define `VkcMemoryBarrier`, `VkcBufferBarrier`
  - [ ] Implement pool and buffer allocation
  - [ ] Implement all cmd* commands

- [ ] Create `tests/test_command.nim`

### Acceptance Criteria

- Command pools work
- Command recording works
- All compute commands work

---

## v0.0.7 - Synchronization & Submission

### Tasks

- [ ] Add to `ffi/vulkan.nim`
  - [ ] Bind `vkCreateFence`
  - [ ] Bind `vkDestroyFence`
  - [ ] Bind `vkWaitForFences`
  - [ ] Bind `vkResetFences`
  - [ ] Bind `vkGetFenceStatus`
  - [ ] Bind `vkCreateSemaphore`
  - [ ] Bind `vkDestroySemaphore`
  - [ ] Bind `vkQueueSubmit`
  - [ ] Bind `vkCreateQueryPool`
  - [ ] Bind `vkDestroyQueryPool`
  - [ ] Bind `vkGetQueryPoolResults`
  - [ ] Bind `vkCmdResetQueryPool`
  - [ ] Bind `vkCmdWriteTimestamp`

- [ ] Create `src/nim_vulkan_compute/sync.nim`
  - [ ] Define `VkcFence`, `VkcSemaphore`
  - [ ] Implement fence operations
  - [ ] Implement semaphore operations
  - [ ] Implement submit with sync

- [ ] Create `src/nim_vulkan_compute/query.nim`
  - [ ] Define `VkcQueryPool`, `VkcQueryType`
  - [ ] Implement timestamp queries
  - [ ] Implement `timestampsToMs`

- [ ] Create `tests/test_sync.nim`
- [ ] Create `tests/test_query.nim`

### Acceptance Criteria

- Fence synchronization works
- Queue submission works
- Timestamp queries work

---

## v0.0.8 - Integration Tests & Polish

### Tasks

- [ ] Create `tests/test_all.nim`
- [ ] Create integration tests
  - [ ] Vector addition with SPIR-V
  - [ ] Matrix multiplication
  - [ ] Indirect dispatch

- [ ] Implement `executeImmediate` helper
- [ ] Documentation
- [ ] Performance benchmarks

### Acceptance Criteria

- All tests pass with 100% coverage

---

## v0.1.0 - Production Release

### Tasks

- [ ] Final review and testing
- [ ] Update version to 0.1.0
- [ ] Tag release

### Acceptance Criteria

- All tests pass
- Works on Vulkan 1.1+ GPUs
