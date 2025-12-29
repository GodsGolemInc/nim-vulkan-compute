# nim-vulkan-compute Design Specification

## Overview

Vulkan Compute backend for Nim ML framework. Provides cross-vendor GPU compute using Vulkan API with SPIR-V shaders.

## Architecture

```
┌─────────────────────────────────────────────┐
│            High-Level API                    │
│  VkDevice / VkContext / VkBuffer            │
│  VkKernel / VkCommandBuffer                 │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│           Mid-Level Wrappers                 │
│  Result types, Resource management          │
│  Descriptor management, Pipeline cache      │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│              Vulkan API FFI                  │
│  libvulkan.so bindings (vkXxx)              │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│              SPIR-V Tools                    │
│  spirv-cross / shaderc (optional)           │
└─────────────────────────────────────────────┘
```

## Key Design Decisions

1. **Compute-only**: Focus on compute pipelines, not graphics
2. **SPIR-V first**: Native SPIR-V kernel support
3. **Descriptor management**: Abstract away descriptor set complexity
4. **Portable**: Run on any Vulkan 1.1+ GPU
5. **Push constants**: Fast parameter passing

## Core Types

### Instance & Device

```nim
type
  VkcInstance* = ref object
    handle*: VkInstance
    debugMessenger*: VkDebugUtilsMessengerEXT
    valid*: bool

  VkcPhysicalDevice* = ref object
    handle*: VkPhysicalDevice
    instance*: VkcInstance
    info*: VkcPhysicalDeviceInfo
    queueFamilies*: seq[VkcQueueFamily]

  VkcPhysicalDeviceInfo* = object
    name*: string
    vendorId*: uint32
    deviceId*: uint32
    deviceType*: VkcDeviceType
    apiVersion*: tuple[major, minor, patch: int]
    driverVersion*: uint32
    # Limits
    maxComputeWorkGroupCount*: tuple[x, y, z: uint32]
    maxComputeWorkGroupSize*: tuple[x, y, z: uint32]
    maxComputeWorkGroupInvocations*: uint32
    maxComputeSharedMemorySize*: uint32
    maxBoundDescriptorSets*: uint32
    maxPushConstantsSize*: uint32
    # Memory
    maxMemoryAllocationCount*: uint32
    maxStorageBufferRange*: uint32
    # Features
    shaderFloat16*: bool
    shaderFloat64*: bool
    shaderInt64*: bool
    shaderInt16*: bool

  VkcDeviceType* = enum
    vdtOther
    vdtIntegratedGpu
    vdtDiscreteGpu
    vdtVirtualGpu
    vdtCpu

  VkcQueueFamily* = object
    index*: uint32
    flags*: set[VkcQueueFlag]
    queueCount*: uint32
    timestampValidBits*: uint32

  VkcQueueFlag* = enum
    vqfGraphics
    vqfCompute
    vqfTransfer
    vqfSparseBinding

  VkcDevice* = ref object
    handle*: VkDevice
    physicalDevice*: VkcPhysicalDevice
    computeQueue*: VkcQueue
    transferQueue*: VkcQueue  # may be nil
    valid*: bool

  VkcQueue* = object
    handle*: VkQueue
    familyIndex*: uint32
```

### Memory & Buffers

```nim
type
  VkcBuffer* = ref object
    handle*: VkBuffer
    memory*: VkDeviceMemory
    device*: VkcDevice
    sizeBytes*: int
    usage*: set[VkcBufferUsage]
    memoryType*: VkcMemoryType
    valid*: bool

  VkcBufferUsage* = enum
    vbuStorageBuffer     # Shader storage buffer
    vbuUniformBuffer     # Uniform buffer
    vbuTransferSrc       # Transfer source
    vbuTransferDst       # Transfer destination
    vbuIndirectBuffer    # Indirect command buffer

  VkcMemoryType* = enum
    vmtDeviceLocal       # GPU memory (fastest)
    vmtHostVisible       # CPU-accessible
    vmtHostCached        # CPU-cached (faster reads)
    vmtHostCoherent      # Coherent (no flush needed)

  VkcStagingBuffer* = ref object
    buffer*: VkcBuffer
    mappedPtr*: pointer
```

### Compute Pipeline

```nim
type
  VkcShaderModule* = ref object
    handle*: VkShaderModule
    device*: VkcDevice
    spirvCode*: seq[uint32]
    entryPoint*: string
    valid*: bool

  VkcPipelineLayout* = ref object
    handle*: VkPipelineLayout
    device*: VkcDevice
    descriptorSetLayouts*: seq[VkcDescriptorSetLayout]
    pushConstantRanges*: seq[VkcPushConstantRange]
    valid*: bool

  VkcPushConstantRange* = object
    stageFlags*: VkShaderStageFlags
    offset*: uint32
    size*: uint32

  VkcComputePipeline* = ref object
    handle*: VkPipeline
    device*: VkcDevice
    layout*: VkcPipelineLayout
    shaderModule*: VkcShaderModule
    specializationInfo*: VkcSpecializationInfo
    valid*: bool

  VkcSpecializationInfo* = object
    entries*: seq[VkcSpecializationEntry]
    data*: seq[byte]

  VkcSpecializationEntry* = object
    constantId*: uint32
    offset*: uint32
    size*: uint32
```

### Descriptors

```nim
type
  VkcDescriptorSetLayout* = ref object
    handle*: VkDescriptorSetLayout
    device*: VkcDevice
    bindings*: seq[VkcDescriptorBinding]
    valid*: bool

  VkcDescriptorBinding* = object
    binding*: uint32
    descriptorType*: VkcDescriptorType
    descriptorCount*: uint32
    stageFlags*: VkShaderStageFlags

  VkcDescriptorType* = enum
    vdtStorageBuffer      # Storage buffer
    vdtUniformBuffer      # Uniform buffer
    vdtStorageImage       # Storage image
    vdtSampledImage       # Sampled image
    vdtSampler            # Sampler

  VkcDescriptorPool* = ref object
    handle*: VkDescriptorPool
    device*: VkcDevice
    maxSets*: uint32
    valid*: bool

  VkcDescriptorSet* = ref object
    handle*: VkDescriptorSet
    pool*: VkcDescriptorPool
    layout*: VkcDescriptorSetLayout
```

### Command Submission

```nim
type
  VkcCommandPool* = ref object
    handle*: VkCommandPool
    device*: VkcDevice
    queueFamilyIndex*: uint32
    valid*: bool

  VkcCommandBuffer* = ref object
    handle*: VkCommandBuffer
    pool*: VkcCommandPool
    level*: VkcCommandBufferLevel
    valid*: bool

  VkcCommandBufferLevel* = enum
    vclPrimary
    vclSecondary

  VkcFence* = ref object
    handle*: VkFence
    device*: VkcDevice
    signaled*: bool
    valid*: bool

  VkcSemaphore* = ref object
    handle*: VkSemaphore
    device*: VkcDevice
    valid*: bool

  VkcQueryPool* = ref object
    handle*: VkQueryPool
    device*: VkcDevice
    queryType*: VkcQueryType
    queryCount*: uint32
    valid*: bool

  VkcQueryType* = enum
    vqtTimestamp
    vqtPipelineStatistics
```

## API Design

### Instance & Device

```nim
# Instance
proc newVkcInstance*(appName: string = "nim-vulkan-compute",
                     enableValidation: bool = false): NvkResult[VkcInstance]
proc destroy*(inst: VkcInstance)

# Physical device enumeration
proc enumeratePhysicalDevices*(inst: VkcInstance): NvkResult[seq[VkcPhysicalDevice]]
proc selectBestComputeDevice*(inst: VkcInstance): NvkResult[VkcPhysicalDevice]

# Logical device
proc newVkcDevice*(physDev: VkcPhysicalDevice,
                   features: set[VkcDeviceFeature] = {}): NvkResult[VkcDevice]
proc destroy*(dev: VkcDevice)
proc waitIdle*(dev: VkcDevice): NvkResult[void]
```

### Memory Operations

```nim
# Buffer allocation
proc newBuffer*(dev: VkcDevice, size: int,
                usage: set[VkcBufferUsage],
                memType: VkcMemoryType = vmtDeviceLocal): NvkResult[VkcBuffer]
proc destroy*(buf: VkcBuffer)

# Staging buffer
proc newStagingBuffer*(dev: VkcDevice, size: int): NvkResult[VkcStagingBuffer]
proc map*(buf: VkcStagingBuffer): NvkResult[pointer]
proc unmap*(buf: VkcStagingBuffer)
proc flush*(buf: VkcStagingBuffer, offset: int = 0,
            size: int = VK_WHOLE_SIZE): NvkResult[void]
proc invalidate*(buf: VkcStagingBuffer, offset: int = 0,
                 size: int = VK_WHOLE_SIZE): NvkResult[void]

# Data transfer (immediate)
proc uploadImmediate*(dev: VkcDevice, buf: VkcBuffer,
                      data: pointer, size: int): NvkResult[void]
proc downloadImmediate*(dev: VkcDevice, buf: VkcBuffer,
                        data: pointer, size: int): NvkResult[void]
```

### Pipeline Creation

```nim
# Shader module
proc newShaderModule*(dev: VkcDevice, spirv: seq[uint32],
                      entryPoint: string = "main"): NvkResult[VkcShaderModule]
proc newShaderModule*(dev: VkcDevice, spirvBytes: seq[byte],
                      entryPoint: string = "main"): NvkResult[VkcShaderModule]
proc destroy*(shader: VkcShaderModule)

# Descriptor set layout
proc newDescriptorSetLayout*(dev: VkcDevice,
                             bindings: seq[VkcDescriptorBinding]): NvkResult[VkcDescriptorSetLayout]
proc destroy*(layout: VkcDescriptorSetLayout)

# Pipeline layout
proc newPipelineLayout*(dev: VkcDevice,
                        setLayouts: seq[VkcDescriptorSetLayout],
                        pushConstantRanges: seq[VkcPushConstantRange] = @[]): NvkResult[VkcPipelineLayout]
proc destroy*(layout: VkcPipelineLayout)

# Compute pipeline
proc newComputePipeline*(dev: VkcDevice, shader: VkcShaderModule,
                         layout: VkcPipelineLayout,
                         specialization: VkcSpecializationInfo = VkcSpecializationInfo()): NvkResult[VkcComputePipeline]
proc destroy*(pipeline: VkcComputePipeline)

# Pipeline cache (optional)
proc newPipelineCache*(dev: VkcDevice,
                       data: seq[byte] = @[]): NvkResult[VkcPipelineCache]
proc getPipelineCacheData*(cache: VkcPipelineCache): NvkResult[seq[byte]]
proc destroy*(cache: VkcPipelineCache)
```

### Descriptor Management

```nim
# Descriptor pool
proc newDescriptorPool*(dev: VkcDevice, maxSets: uint32,
                        poolSizes: seq[tuple[dtype: VkcDescriptorType, count: uint32]]): NvkResult[VkcDescriptorPool]
proc destroy*(pool: VkcDescriptorPool)
proc reset*(pool: VkcDescriptorPool): NvkResult[void]

# Descriptor set
proc allocateDescriptorSet*(pool: VkcDescriptorPool,
                            layout: VkcDescriptorSetLayout): NvkResult[VkcDescriptorSet]
proc allocateDescriptorSets*(pool: VkcDescriptorPool,
                             layouts: seq[VkcDescriptorSetLayout]): NvkResult[seq[VkcDescriptorSet]]

# Update descriptor set
proc updateStorageBuffer*(set: VkcDescriptorSet, binding: uint32,
                          buf: VkcBuffer, offset: int = 0,
                          range: int = VK_WHOLE_SIZE)
proc updateUniformBuffer*(set: VkcDescriptorSet, binding: uint32,
                          buf: VkcBuffer, offset: int = 0,
                          range: int = VK_WHOLE_SIZE)
proc updateDescriptors*(set: VkcDescriptorSet,
                        writes: seq[VkcDescriptorWrite])
```

### Command Recording

```nim
# Command pool
proc newCommandPool*(dev: VkcDevice,
                     queueFamilyIndex: uint32,
                     flags: set[VkcCommandPoolFlag] = {}): NvkResult[VkcCommandPool]
proc destroy*(pool: VkcCommandPool)
proc reset*(pool: VkcCommandPool): NvkResult[void]

# Command buffer
proc allocateCommandBuffer*(pool: VkcCommandPool,
                            level: VkcCommandBufferLevel = vclPrimary): NvkResult[VkcCommandBuffer]
proc allocateCommandBuffers*(pool: VkcCommandPool, count: int,
                             level: VkcCommandBufferLevel = vclPrimary): NvkResult[seq[VkcCommandBuffer]]
proc reset*(cmd: VkcCommandBuffer): NvkResult[void]

# Recording
proc begin*(cmd: VkcCommandBuffer,
            flags: set[VkcCommandBufferUsage] = {}): NvkResult[void]
proc finish*(cmd: VkcCommandBuffer): NvkResult[void]

# Commands
proc cmdBindPipeline*(cmd: VkcCommandBuffer, pipeline: VkcComputePipeline)
proc cmdBindDescriptorSets*(cmd: VkcCommandBuffer, layout: VkcPipelineLayout,
                            firstSet: uint32, sets: seq[VkcDescriptorSet],
                            dynamicOffsets: seq[uint32] = @[])
proc cmdPushConstants*[T](cmd: VkcCommandBuffer, layout: VkcPipelineLayout,
                          stageFlags: VkShaderStageFlags, offset: uint32,
                          data: T)
proc cmdDispatch*(cmd: VkcCommandBuffer,
                  groupCountX, groupCountY, groupCountZ: uint32)
proc cmdDispatchIndirect*(cmd: VkcCommandBuffer, buffer: VkcBuffer,
                          offset: int)
proc cmdCopyBuffer*(cmd: VkcCommandBuffer, src, dst: VkcBuffer,
                    srcOffset, dstOffset: int, size: int)
proc cmdFillBuffer*(cmd: VkcCommandBuffer, buffer: VkcBuffer,
                    offset, size: int, data: uint32)
proc cmdPipelineBarrier*(cmd: VkcCommandBuffer,
                         srcStage, dstStage: VkPipelineStageFlags,
                         memoryBarriers: seq[VkcMemoryBarrier] = @[],
                         bufferBarriers: seq[VkcBufferBarrier] = @[])
proc cmdResetQueryPool*(cmd: VkcCommandBuffer, pool: VkcQueryPool,
                        firstQuery, queryCount: uint32)
proc cmdWriteTimestamp*(cmd: VkcCommandBuffer, stage: VkPipelineStageFlagBits,
                        pool: VkcQueryPool, query: uint32)
```

### Synchronization & Submission

```nim
# Fence
proc newFence*(dev: VkcDevice, signaled: bool = false): NvkResult[VkcFence]
proc destroy*(fence: VkcFence)
proc wait*(fence: VkcFence, timeout: uint64 = high(uint64)): NvkResult[bool]
proc reset*(fence: VkcFence): NvkResult[void]
proc isSignaled*(fence: VkcFence): bool

# Semaphore
proc newSemaphore*(dev: VkcDevice): NvkResult[VkcSemaphore]
proc destroy*(sem: VkcSemaphore)

# Submission
proc submit*(queue: VkcQueue, cmd: VkcCommandBuffer,
             fence: VkcFence = nil): NvkResult[void]
proc submit*(queue: VkcQueue, cmds: seq[VkcCommandBuffer],
             waitSemaphores: seq[tuple[sem: VkcSemaphore, stage: VkPipelineStageFlags]] = @[],
             signalSemaphores: seq[VkcSemaphore] = @[],
             fence: VkcFence = nil): NvkResult[void]
proc waitIdle*(queue: VkcQueue): NvkResult[void]

# One-shot execution helper
proc executeImmediate*(dev: VkcDevice,
                       record: proc(cmd: VkcCommandBuffer)): NvkResult[void]
```

### Query & Profiling

```nim
# Query pool
proc newQueryPool*(dev: VkcDevice, queryType: VkcQueryType,
                   queryCount: uint32): NvkResult[VkcQueryPool]
proc destroy*(pool: VkcQueryPool)
proc getResults*[T](pool: VkcQueryPool, firstQuery, queryCount: uint32,
                    stride: int = sizeof(T),
                    flags: set[VkcQueryResultFlag] = {}): NvkResult[seq[T]]

# Timestamp conversion
proc getTimestampPeriod*(dev: VkcDevice): float  # nanoseconds
proc timestampsToMs*(dev: VkcDevice, start, stop: uint64): float
```

## FFI Bindings Required

### Vulkan API (libvulkan.so)

```nim
# Instance
proc vkCreateInstance*(pCreateInfo: ptr VkInstanceCreateInfo,
                       pAllocator: ptr VkAllocationCallbacks,
                       pInstance: ptr VkInstance): VkResult
proc vkDestroyInstance*(instance: VkInstance,
                        pAllocator: ptr VkAllocationCallbacks)

# Physical device
proc vkEnumeratePhysicalDevices*(instance: VkInstance, pCount: ptr uint32,
                                  pPhysicalDevices: ptr VkPhysicalDevice): VkResult
proc vkGetPhysicalDeviceProperties*(physicalDevice: VkPhysicalDevice,
                                     pProperties: ptr VkPhysicalDeviceProperties)
proc vkGetPhysicalDeviceQueueFamilyProperties*(physicalDevice: VkPhysicalDevice,
                                                pCount: ptr uint32,
                                                pQueueFamilyProperties: ptr VkQueueFamilyProperties)
proc vkGetPhysicalDeviceMemoryProperties*(physicalDevice: VkPhysicalDevice,
                                           pMemoryProperties: ptr VkPhysicalDeviceMemoryProperties)

# Device
proc vkCreateDevice*(physicalDevice: VkPhysicalDevice,
                     pCreateInfo: ptr VkDeviceCreateInfo,
                     pAllocator: ptr VkAllocationCallbacks,
                     pDevice: ptr VkDevice): VkResult
proc vkDestroyDevice*(device: VkDevice, pAllocator: ptr VkAllocationCallbacks)
proc vkGetDeviceQueue*(device: VkDevice, queueFamilyIndex, queueIndex: uint32,
                       pQueue: ptr VkQueue)
proc vkDeviceWaitIdle*(device: VkDevice): VkResult

# Memory
proc vkAllocateMemory*(device: VkDevice, pAllocateInfo: ptr VkMemoryAllocateInfo,
                       pAllocator: ptr VkAllocationCallbacks,
                       pMemory: ptr VkDeviceMemory): VkResult
proc vkFreeMemory*(device: VkDevice, memory: VkDeviceMemory,
                   pAllocator: ptr VkAllocationCallbacks)
proc vkMapMemory*(device: VkDevice, memory: VkDeviceMemory,
                  offset, size: VkDeviceSize, flags: VkMemoryMapFlags,
                  ppData: ptr pointer): VkResult
proc vkUnmapMemory*(device: VkDevice, memory: VkDeviceMemory)
proc vkFlushMappedMemoryRanges*(device: VkDevice, memoryRangeCount: uint32,
                                 pMemoryRanges: ptr VkMappedMemoryRange): VkResult

# Buffer
proc vkCreateBuffer*(device: VkDevice, pCreateInfo: ptr VkBufferCreateInfo,
                     pAllocator: ptr VkAllocationCallbacks,
                     pBuffer: ptr VkBuffer): VkResult
proc vkDestroyBuffer*(device: VkDevice, buffer: VkBuffer,
                      pAllocator: ptr VkAllocationCallbacks)
proc vkGetBufferMemoryRequirements*(device: VkDevice, buffer: VkBuffer,
                                     pMemoryRequirements: ptr VkMemoryRequirements)
proc vkBindBufferMemory*(device: VkDevice, buffer: VkBuffer,
                         memory: VkDeviceMemory, memoryOffset: VkDeviceSize): VkResult

# Shader module
proc vkCreateShaderModule*(device: VkDevice, pCreateInfo: ptr VkShaderModuleCreateInfo,
                           pAllocator: ptr VkAllocationCallbacks,
                           pShaderModule: ptr VkShaderModule): VkResult
proc vkDestroyShaderModule*(device: VkDevice, shaderModule: VkShaderModule,
                            pAllocator: ptr VkAllocationCallbacks)

# Pipeline
proc vkCreateComputePipelines*(device: VkDevice, pipelineCache: VkPipelineCache,
                                createInfoCount: uint32,
                                pCreateInfos: ptr VkComputePipelineCreateInfo,
                                pAllocator: ptr VkAllocationCallbacks,
                                pPipelines: ptr VkPipeline): VkResult
proc vkDestroyPipeline*(device: VkDevice, pipeline: VkPipeline,
                        pAllocator: ptr VkAllocationCallbacks)
proc vkCreatePipelineLayout*(device: VkDevice, pCreateInfo: ptr VkPipelineLayoutCreateInfo,
                              pAllocator: ptr VkAllocationCallbacks,
                              pPipelineLayout: ptr VkPipelineLayout): VkResult
proc vkDestroyPipelineLayout*(device: VkDevice, pipelineLayout: VkPipelineLayout,
                               pAllocator: ptr VkAllocationCallbacks)

# Descriptor set
proc vkCreateDescriptorSetLayout*(device: VkDevice, pCreateInfo: ptr VkDescriptorSetLayoutCreateInfo,
                                   pAllocator: ptr VkAllocationCallbacks,
                                   pSetLayout: ptr VkDescriptorSetLayout): VkResult
proc vkDestroyDescriptorSetLayout*(device: VkDevice, descriptorSetLayout: VkDescriptorSetLayout,
                                    pAllocator: ptr VkAllocationCallbacks)
proc vkCreateDescriptorPool*(device: VkDevice, pCreateInfo: ptr VkDescriptorPoolCreateInfo,
                              pAllocator: ptr VkAllocationCallbacks,
                              pDescriptorPool: ptr VkDescriptorPool): VkResult
proc vkDestroyDescriptorPool*(device: VkDevice, descriptorPool: VkDescriptorPool,
                               pAllocator: ptr VkAllocationCallbacks)
proc vkAllocateDescriptorSets*(device: VkDevice, pAllocateInfo: ptr VkDescriptorSetAllocateInfo,
                                pDescriptorSets: ptr VkDescriptorSet): VkResult
proc vkUpdateDescriptorSets*(device: VkDevice, descriptorWriteCount: uint32,
                              pDescriptorWrites: ptr VkWriteDescriptorSet,
                              descriptorCopyCount: uint32,
                              pDescriptorCopies: ptr VkCopyDescriptorSet)

# Command pool & buffer
proc vkCreateCommandPool*(device: VkDevice, pCreateInfo: ptr VkCommandPoolCreateInfo,
                           pAllocator: ptr VkAllocationCallbacks,
                           pCommandPool: ptr VkCommandPool): VkResult
proc vkDestroyCommandPool*(device: VkDevice, commandPool: VkCommandPool,
                            pAllocator: ptr VkAllocationCallbacks)
proc vkAllocateCommandBuffers*(device: VkDevice, pAllocateInfo: ptr VkCommandBufferAllocateInfo,
                                pCommandBuffers: ptr VkCommandBuffer): VkResult
proc vkBeginCommandBuffer*(commandBuffer: VkCommandBuffer,
                            pBeginInfo: ptr VkCommandBufferBeginInfo): VkResult
proc vkEndCommandBuffer*(commandBuffer: VkCommandBuffer): VkResult
proc vkCmdBindPipeline*(commandBuffer: VkCommandBuffer,
                        pipelineBindPoint: VkPipelineBindPoint, pipeline: VkPipeline)
proc vkCmdBindDescriptorSets*(commandBuffer: VkCommandBuffer,
                               pipelineBindPoint: VkPipelineBindPoint,
                               layout: VkPipelineLayout, firstSet: uint32,
                               descriptorSetCount: uint32, pDescriptorSets: ptr VkDescriptorSet,
                               dynamicOffsetCount: uint32, pDynamicOffsets: ptr uint32)
proc vkCmdDispatch*(commandBuffer: VkCommandBuffer,
                    groupCountX, groupCountY, groupCountZ: uint32)
proc vkCmdPipelineBarrier*(commandBuffer: VkCommandBuffer,
                            srcStageMask, dstStageMask: VkPipelineStageFlags,
                            dependencyFlags: VkDependencyFlags,
                            memoryBarrierCount: uint32, pMemoryBarriers: ptr VkMemoryBarrier,
                            bufferMemoryBarrierCount: uint32, pBufferMemoryBarriers: ptr VkBufferMemoryBarrier,
                            imageMemoryBarrierCount: uint32, pImageMemoryBarriers: ptr VkImageMemoryBarrier)
proc vkCmdCopyBuffer*(commandBuffer: VkCommandBuffer, srcBuffer, dstBuffer: VkBuffer,
                      regionCount: uint32, pRegions: ptr VkBufferCopy)

# Synchronization
proc vkCreateFence*(device: VkDevice, pCreateInfo: ptr VkFenceCreateInfo,
                    pAllocator: ptr VkAllocationCallbacks, pFence: ptr VkFence): VkResult
proc vkDestroyFence*(device: VkDevice, fence: VkFence, pAllocator: ptr VkAllocationCallbacks)
proc vkWaitForFences*(device: VkDevice, fenceCount: uint32, pFences: ptr VkFence,
                      waitAll: VkBool32, timeout: uint64): VkResult
proc vkResetFences*(device: VkDevice, fenceCount: uint32, pFences: ptr VkFence): VkResult
proc vkQueueSubmit*(queue: VkQueue, submitCount: uint32,
                    pSubmits: ptr VkSubmitInfo, fence: VkFence): VkResult
proc vkQueueWaitIdle*(queue: VkQueue): VkResult
```

## Error Handling

```nim
type
  NvkErrorKind* = enum
    # Initialization
    ekNotReady
    ekInstanceCreationFailed
    ekNoSuitableDevice
    # Memory
    ekOutOfHostMemory
    ekOutOfDeviceMemory
    ekMemoryMapFailed
    # Pipeline
    ekShaderCompilationFailed
    ekPipelineCreationFailed
    ekInvalidSPIRV
    # Execution
    ekCommandBufferFailed
    ekSubmissionFailed
    ekTimeout
    ekDeviceLost
    # General
    ekValidationError
    ekUnknown

  NvkError* = object
    kind*: NvkErrorKind
    message*: string
    vkResult*: VkResult

  NvkResult*[T] = object
    case isOk*: bool
    of true:
      value*: T
    of false:
      error*: NvkError
```

## File Structure

```
nim-vulkan-compute/
├── src/nim_vulkan_compute/
│   ├── nim_vulkan_compute.nim  # Main entry, re-exports
│   ├── ffi/
│   │   ├── vulkan.nim          # Vulkan bindings
│   │   └── types.nim           # VkXxx types
│   ├── instance.nim            # VkcInstance
│   ├── device.nim              # VkcPhysicalDevice, VkcDevice
│   ├── buffer.nim              # VkcBuffer, VkcStagingBuffer
│   ├── shader.nim              # VkcShaderModule
│   ├── pipeline.nim            # VkcComputePipeline, VkcPipelineLayout
│   ├── descriptor.nim          # VkcDescriptorSetLayout, Pool, Set
│   ├── command.nim             # VkcCommandPool, VkcCommandBuffer
│   ├── sync.nim                # VkcFence, VkcSemaphore
│   ├── query.nim               # VkcQueryPool
│   ├── errors.nim              # Error types
│   └── utils.nim               # Utilities
├── tests/
│   ├── test_all.nim
│   ├── test_instance.nim
│   ├── test_device.nim
│   ├── test_buffer.nim
│   ├── test_pipeline.nim
│   └── test_compute.nim
├── specs/
│   ├── design.md               # This file
│   ├── tasks.md                # Implementation tasks
│   └── ffi.md                  # FFI details
└── nim_vulkan_compute.nimble
```

## Dependencies

- Vulkan 1.1+ SDK
- Optional: shaderc (GLSL to SPIR-V), spirv-cross

## Platform Support

- Linux, Windows, macOS (via MoltenVK)
- Any Vulkan 1.1+ GPU
