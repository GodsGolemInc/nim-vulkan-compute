## The Vulkan structures and entry points the compute device uses,
## opened when the device opens, not when the program starts.
##
## Why not `{.dynlib.}` like `ffi/vulkan.nim`: a `{.dynlib.}` library is loaded at program
## start, so a build with `-d:computeVulkan` could not start on a machine without a Vulkan
## driver, and `selectDevice("auto")` could never move on to another device. Here a missing
## library or entry point is an error value.
##
## Only `vkGetInstanceProcAddr` is taken from the library; every other entry point is asked of
## the instance or the device, as the Vulkan loader expects. The structures are written field
## for field from `vulkan_core.h` (Vulkan-Headers 1.4.363): dispatchable handles are `pointer`,
## the others `uint64`, enums `int32`, flags and `VkBool32` `uint32`.
## `tests/external/test_layout.nim` compares every size and field offset with the header.

import std/dynlib
import results
import nim_vendor_lib/vendor_lib

type
  VkResult* = int32

  VkApplicationInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    pApplicationName*: cstring
    applicationVersion*: uint32
    pEngineName*: cstring
    engineVersion*: uint32
    apiVersion*: uint32
  VkInstanceCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    pApplicationInfo*: pointer
    enabledLayerCount*: uint32
    ppEnabledLayerNames*: cstringArray
    enabledExtensionCount*: uint32
    ppEnabledExtensionNames*: cstringArray
  VkDeviceQueueCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    queueFamilyIndex*: uint32
    queueCount*: uint32
    pQueuePriorities*: pointer
  VkDeviceCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    queueCreateInfoCount*: uint32
    pQueueCreateInfos*: pointer
    enabledLayerCount*: uint32
    ppEnabledLayerNames*: cstringArray
    enabledExtensionCount*: uint32
    ppEnabledExtensionNames*: cstringArray
    pEnabledFeatures*: pointer
  VkSubmitInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    waitSemaphoreCount*: uint32
    pWaitSemaphores*: pointer
    pWaitDstStageMask*: pointer
    commandBufferCount*: uint32
    pCommandBuffers*: pointer
    signalSemaphoreCount*: uint32
    pSignalSemaphores*: pointer
  VkMemoryAllocateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    allocationSize*: uint64
    memoryTypeIndex*: uint32
  VkFenceCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
  VkBufferCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    size*: uint64
    usage*: uint32
    sharingMode*: int32
    queueFamilyIndexCount*: uint32
    pQueueFamilyIndices*: pointer
  VkShaderModuleCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    codeSize*: csize_t
    pCode*: pointer
  VkPipelineShaderStageCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    stage*: int32
    module*: uint64
    pName*: cstring
    pSpecializationInfo*: pointer
  VkComputePipelineCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    stage*: VkPipelineShaderStageCreateInfo
    layout*: uint64
    basePipelineHandle*: uint64
    basePipelineIndex*: int32
  VkPipelineLayoutCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    setLayoutCount*: uint32
    pSetLayouts*: pointer
    pushConstantRangeCount*: uint32
    pPushConstantRanges*: pointer
  VkPushConstantRange* {.bycopy.} = object
    stageFlags*: uint32
    offset*: uint32
    size*: uint32
  VkCommandPoolCreateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    queueFamilyIndex*: uint32
  VkCommandBufferAllocateInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    commandPool*: uint64
    level*: int32
    commandBufferCount*: uint32
  VkCommandBufferBeginInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    pInheritanceInfo*: pointer
  VkMemoryBarrier* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    srcAccessMask*: uint32
    dstAccessMask*: uint32
  VkPhysicalDeviceFeatures* {.bycopy.} = object
    robustBufferAccess*: uint32
    fullDrawIndexUint32*: uint32
    imageCubeArray*: uint32
    independentBlend*: uint32
    geometryShader*: uint32
    tessellationShader*: uint32
    sampleRateShading*: uint32
    dualSrcBlend*: uint32
    logicOp*: uint32
    multiDrawIndirect*: uint32
    drawIndirectFirstInstance*: uint32
    depthClamp*: uint32
    depthBiasClamp*: uint32
    fillModeNonSolid*: uint32
    depthBounds*: uint32
    wideLines*: uint32
    largePoints*: uint32
    alphaToOne*: uint32
    multiViewport*: uint32
    samplerAnisotropy*: uint32
    textureCompressionETC2*: uint32
    textureCompressionASTC_LDR*: uint32
    textureCompressionBC*: uint32
    occlusionQueryPrecise*: uint32
    pipelineStatisticsQuery*: uint32
    vertexPipelineStoresAndAtomics*: uint32
    fragmentStoresAndAtomics*: uint32
    shaderTessellationAndGeometryPointSize*: uint32
    shaderImageGatherExtended*: uint32
    shaderStorageImageExtendedFormats*: uint32
    shaderStorageImageMultisample*: uint32
    shaderStorageImageReadWithoutFormat*: uint32
    shaderStorageImageWriteWithoutFormat*: uint32
    shaderUniformBufferArrayDynamicIndexing*: uint32
    shaderSampledImageArrayDynamicIndexing*: uint32
    shaderStorageBufferArrayDynamicIndexing*: uint32
    shaderStorageImageArrayDynamicIndexing*: uint32
    shaderClipDistance*: uint32
    shaderCullDistance*: uint32
    shaderFloat64*: uint32
    shaderInt64*: uint32
    shaderInt16*: uint32
    shaderResourceResidency*: uint32
    shaderResourceMinLod*: uint32
    sparseBinding*: uint32
    sparseResidencyBuffer*: uint32
    sparseResidencyImage2D*: uint32
    sparseResidencyImage3D*: uint32
    sparseResidency2Samples*: uint32
    sparseResidency4Samples*: uint32
    sparseResidency8Samples*: uint32
    sparseResidency16Samples*: uint32
    sparseResidencyAliased*: uint32
    variableMultisampleRate*: uint32
    inheritedQueries*: uint32
  VkPhysicalDeviceFeatures2* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    features*: VkPhysicalDeviceFeatures
  VkPhysicalDeviceBufferDeviceAddressFeatures* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    bufferDeviceAddress*: uint32
    bufferDeviceAddressCaptureReplay*: uint32
    bufferDeviceAddressMultiDevice*: uint32
  VkPhysicalDeviceScalarBlockLayoutFeatures* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    scalarBlockLayout*: uint32
  VkPhysicalDevice8BitStorageFeatures* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    storageBuffer8BitAccess*: uint32
    uniformAndStorageBuffer8BitAccess*: uint32
    storagePushConstant8*: uint32
  VkPhysicalDevice16BitStorageFeatures* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    storageBuffer16BitAccess*: uint32
    uniformAndStorageBuffer16BitAccess*: uint32
    storagePushConstant16*: uint32
    storageInputOutput16*: uint32
  VkPhysicalDeviceShaderFloat16Int8Features* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    shaderFloat16*: uint32
    shaderInt8*: uint32
  VkMemoryAllocateFlagsInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    flags*: uint32
    deviceMask*: uint32
  VkBufferDeviceAddressInfo* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    buffer*: uint64
  VkExtensionProperties* {.bycopy.} = object
    extensionName*: array[256, char]
    specVersion*: uint32
  VkPhysicalDeviceLimits* {.bycopy.} = object
    maxImageDimension1D*: uint32
    maxImageDimension2D*: uint32
    maxImageDimension3D*: uint32
    maxImageDimensionCube*: uint32
    maxImageArrayLayers*: uint32
    maxTexelBufferElements*: uint32
    maxUniformBufferRange*: uint32
    maxStorageBufferRange*: uint32
    maxPushConstantsSize*: uint32
    maxMemoryAllocationCount*: uint32
    maxSamplerAllocationCount*: uint32
    bufferImageGranularity*: uint64
    sparseAddressSpaceSize*: uint64
    maxBoundDescriptorSets*: uint32
    maxPerStageDescriptorSamplers*: uint32
    maxPerStageDescriptorUniformBuffers*: uint32
    maxPerStageDescriptorStorageBuffers*: uint32
    maxPerStageDescriptorSampledImages*: uint32
    maxPerStageDescriptorStorageImages*: uint32
    maxPerStageDescriptorInputAttachments*: uint32
    maxPerStageResources*: uint32
    maxDescriptorSetSamplers*: uint32
    maxDescriptorSetUniformBuffers*: uint32
    maxDescriptorSetUniformBuffersDynamic*: uint32
    maxDescriptorSetStorageBuffers*: uint32
    maxDescriptorSetStorageBuffersDynamic*: uint32
    maxDescriptorSetSampledImages*: uint32
    maxDescriptorSetStorageImages*: uint32
    maxDescriptorSetInputAttachments*: uint32
    maxVertexInputAttributes*: uint32
    maxVertexInputBindings*: uint32
    maxVertexInputAttributeOffset*: uint32
    maxVertexInputBindingStride*: uint32
    maxVertexOutputComponents*: uint32
    maxTessellationGenerationLevel*: uint32
    maxTessellationPatchSize*: uint32
    maxTessellationControlPerVertexInputComponents*: uint32
    maxTessellationControlPerVertexOutputComponents*: uint32
    maxTessellationControlPerPatchOutputComponents*: uint32
    maxTessellationControlTotalOutputComponents*: uint32
    maxTessellationEvaluationInputComponents*: uint32
    maxTessellationEvaluationOutputComponents*: uint32
    maxGeometryShaderInvocations*: uint32
    maxGeometryInputComponents*: uint32
    maxGeometryOutputComponents*: uint32
    maxGeometryOutputVertices*: uint32
    maxGeometryTotalOutputComponents*: uint32
    maxFragmentInputComponents*: uint32
    maxFragmentOutputAttachments*: uint32
    maxFragmentDualSrcAttachments*: uint32
    maxFragmentCombinedOutputResources*: uint32
    maxComputeSharedMemorySize*: uint32
    maxComputeWorkGroupCount*: array[3, uint32]
    maxComputeWorkGroupInvocations*: uint32
    maxComputeWorkGroupSize*: array[3, uint32]
    subPixelPrecisionBits*: uint32
    subTexelPrecisionBits*: uint32
    mipmapPrecisionBits*: uint32
    maxDrawIndexedIndexValue*: uint32
    maxDrawIndirectCount*: uint32
    maxSamplerLodBias*: float32
    maxSamplerAnisotropy*: float32
    maxViewports*: uint32
    maxViewportDimensions*: array[2, uint32]
    viewportBoundsRange*: array[2, float32]
    viewportSubPixelBits*: uint32
    minMemoryMapAlignment*: csize_t
    minTexelBufferOffsetAlignment*: uint64
    minUniformBufferOffsetAlignment*: uint64
    minStorageBufferOffsetAlignment*: uint64
    minTexelOffset*: int32
    maxTexelOffset*: uint32
    minTexelGatherOffset*: int32
    maxTexelGatherOffset*: uint32
    minInterpolationOffset*: float32
    maxInterpolationOffset*: float32
    subPixelInterpolationOffsetBits*: uint32
    maxFramebufferWidth*: uint32
    maxFramebufferHeight*: uint32
    maxFramebufferLayers*: uint32
    framebufferColorSampleCounts*: uint32
    framebufferDepthSampleCounts*: uint32
    framebufferStencilSampleCounts*: uint32
    framebufferNoAttachmentsSampleCounts*: uint32
    maxColorAttachments*: uint32
    sampledImageColorSampleCounts*: uint32
    sampledImageIntegerSampleCounts*: uint32
    sampledImageDepthSampleCounts*: uint32
    sampledImageStencilSampleCounts*: uint32
    storageImageSampleCounts*: uint32
    maxSampleMaskWords*: uint32
    timestampComputeAndGraphics*: uint32
    timestampPeriod*: float32
    maxClipDistances*: uint32
    maxCullDistances*: uint32
    maxCombinedClipAndCullDistances*: uint32
    discreteQueuePriorities*: uint32
    pointSizeRange*: array[2, float32]
    lineWidthRange*: array[2, float32]
    pointSizeGranularity*: float32
    lineWidthGranularity*: float32
    strictLines*: uint32
    standardSampleLocations*: uint32
    optimalBufferCopyOffsetAlignment*: uint64
    optimalBufferCopyRowPitchAlignment*: uint64
    nonCoherentAtomSize*: uint64
  VkPhysicalDeviceSparseProperties* {.bycopy.} = object
    residencyStandard2DBlockShape*: uint32
    residencyStandard2DMultisampleBlockShape*: uint32
    residencyStandard3DBlockShape*: uint32
    residencyAlignedMipSize*: uint32
    residencyNonResidentStrict*: uint32
  VkPhysicalDeviceProperties* {.bycopy.} = object
    apiVersion*: uint32
    driverVersion*: uint32
    vendorID*: uint32
    deviceID*: uint32
    deviceType*: int32
    deviceName*: array[256, char]
    pipelineCacheUUID*: array[16, uint8]
    limits*: VkPhysicalDeviceLimits
    sparseProperties*: VkPhysicalDeviceSparseProperties
  VkExtent3D* {.bycopy.} = object
    width*: uint32
    height*: uint32
    depth*: uint32
  VkQueueFamilyProperties* {.bycopy.} = object
    queueFlags*: uint32
    queueCount*: uint32
    timestampValidBits*: uint32
    minImageTransferGranularity*: VkExtent3D
  VkMemoryRequirements* {.bycopy.} = object
    size*: uint64
    alignment*: uint64
    memoryTypeBits*: uint32
  VkMemoryType* {.bycopy.} = object
    propertyFlags*: uint32
    heapIndex*: uint32
  VkMemoryHeap* {.bycopy.} = object
    size*: uint64
    flags*: uint32
  VkPhysicalDeviceFloatControlsProperties* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    denormBehaviorIndependence*: int32
    roundingModeIndependence*: int32
    shaderSignedZeroInfNanPreserveFloat16*: uint32
    shaderSignedZeroInfNanPreserveFloat32*: uint32
    shaderSignedZeroInfNanPreserveFloat64*: uint32
    shaderDenormPreserveFloat16*: uint32
    shaderDenormPreserveFloat32*: uint32
    shaderDenormPreserveFloat64*: uint32
    shaderDenormFlushToZeroFloat16*: uint32
    shaderDenormFlushToZeroFloat32*: uint32
    shaderDenormFlushToZeroFloat64*: uint32
    shaderRoundingModeRTEFloat16*: uint32
    shaderRoundingModeRTEFloat32*: uint32
    shaderRoundingModeRTEFloat64*: uint32
    shaderRoundingModeRTZFloat16*: uint32
    shaderRoundingModeRTZFloat32*: uint32
    shaderRoundingModeRTZFloat64*: uint32
  VkPhysicalDeviceProperties2* {.bycopy.} = object
    sType*: int32
    pNext*: pointer
    properties*: VkPhysicalDeviceProperties
  VkPhysicalDeviceMemoryProperties* {.bycopy.} = object
    memoryTypeCount*: uint32
    memoryTypes*: array[32, VkMemoryType]
    memoryHeapCount*: uint32
    memoryHeaps*: array[16, VkMemoryHeap]

const
  vkStructureTypeApplicationInfo* = 0'i32
  vkStructureTypeInstanceCreateInfo* = 1'i32
  vkStructureTypeDeviceQueueCreateInfo* = 2'i32
  vkStructureTypeDeviceCreateInfo* = 3'i32
  vkStructureTypeSubmitInfo* = 4'i32
  vkStructureTypeMemoryAllocateInfo* = 5'i32
  vkStructureTypeFenceCreateInfo* = 8'i32
  vkStructureTypeBufferCreateInfo* = 12'i32
  vkStructureTypeShaderModuleCreateInfo* = 16'i32
  vkStructureTypePipelineShaderStageCreateInfo* = 18'i32
  vkStructureTypeComputePipelineCreateInfo* = 29'i32
  vkStructureTypePipelineLayoutCreateInfo* = 30'i32
  vkStructureTypeCommandPoolCreateInfo* = 39'i32
  vkStructureTypeCommandBufferAllocateInfo* = 40'i32
  vkStructureTypeCommandBufferBeginInfo* = 42'i32
  vkStructureTypeMemoryBarrier* = 46'i32
  vkStructureTypePhysicalDeviceFeatures2* = 1000059000'i32
  vkStructureTypePhysicalDeviceProperties2* = 1000059001'i32
  vkStructureTypePhysicalDeviceFloatControlsProperties* = 1000197000'i32
  vkStructureTypeMemoryAllocateFlagsInfo* = 1000060000'i32
  vkStructureTypePhysicalDevice16BitStorageFeatures* = 1000083000'i32
  vkStructureTypePhysicalDeviceShaderFloat16Int8Features* = 1000082000'i32
  vkStructureTypePhysicalDevice8BitStorageFeatures* = 1000177000'i32
  vkStructureTypePhysicalDeviceScalarBlockLayoutFeatures* = 1000221000'i32
  vkStructureTypeBufferDeviceAddressInfo* = 1000244001'i32
  vkStructureTypePhysicalDeviceBufferDeviceAddressFeatures* = 1000257000'i32

  vkSuccess* = 0'i32
  vkTimeout* = 2'i32
  vkQueueComputeBit* = 0x2'u32
  vkMemoryPropertyDeviceLocal* = 0x1'u32
  vkMemoryPropertyHostVisible* = 0x2'u32
  vkMemoryPropertyHostCoherent* = 0x4'u32
  vkBufferUsageTransferSrc* = 0x1'u32
  vkBufferUsageTransferDst* = 0x2'u32
  vkBufferUsageStorageBuffer* = 0x20'u32
  vkBufferUsageShaderDeviceAddress* = 0x20000'u32
  vkMemoryAllocateDeviceAddress* = 0x2'u32
  vkShaderStageCompute* = 0x20'u32
  vkPipelineBindPointCompute* = 1'u32
  vkCommandPoolResetCommandBuffer* = 0x2'u32
  vkCommandBufferOneTimeSubmit* = 0x1'u32
  vkPipelineStageComputeShader* = 0x800'u32
  vkPipelineStageHost* = 0x4000'u32
  vkAccessShaderRead* = 0x20'u32
  vkAccessShaderWrite* = 0x40'u32
  vkAccessHostRead* = 0x2000'u32
  vkAccessHostWrite* = 0x4000'u32
  vkInstanceCreateEnumeratePortability* = 0x1'u32
  vkWholeSize* = not 0'u64

func vkMakeApiVersion*(major, minor: uint32): uint32 = (major shl 22) or (minor shl 12)
func vkApiMajor*(v: uint32): uint32 = v shr 22
func vkApiMinor*(v: uint32): uint32 = (v shr 12) and 0x3FF'u32

type
  VkProc = proc () {.cdecl, gcsafe, raises: [].}
  GetInstanceProcAddr = proc (instance: pointer, name: cstring): VkProc {.cdecl, gcsafe, raises: [].}
  GetDeviceProcAddr = proc (device: pointer, name: cstring): VkProc {.cdecl, gcsafe, raises: [].}

  VulkanGlobal* = object
    ## What the library answers before there is an instance.
    getInstanceProcAddr*: GetInstanceProcAddr
    createInstance*: proc (info: ptr VkInstanceCreateInfo, alloc: pointer, instance: ptr pointer): VkResult {.cdecl, gcsafe, raises: [].}
    enumerateInstanceExtensionProperties*: proc (layer: cstring, count: ptr uint32,
                                                 props: ptr VkExtensionProperties): VkResult {.cdecl, gcsafe, raises: [].}

  VulkanInstanceApi* = object
    destroyInstance*: proc (instance: pointer, alloc: pointer) {.cdecl, gcsafe, raises: [].}
    enumeratePhysicalDevices*: proc (instance: pointer, count: ptr uint32, devices: ptr pointer): VkResult {.cdecl, gcsafe, raises: [].}
    getPhysicalDeviceProperties*: proc (phys: pointer, props: ptr VkPhysicalDeviceProperties) {.cdecl, gcsafe, raises: [].}
    getPhysicalDeviceQueueFamilyProperties*: proc (phys: pointer, count: ptr uint32,
                                                   props: ptr VkQueueFamilyProperties) {.cdecl, gcsafe, raises: [].}
    getPhysicalDeviceMemoryProperties*: proc (phys: pointer, props: ptr VkPhysicalDeviceMemoryProperties) {.cdecl, gcsafe, raises: [].}
    getPhysicalDeviceProperties2*: proc (phys: pointer, props: ptr VkPhysicalDeviceProperties2) {.cdecl, gcsafe, raises: [].}
    getPhysicalDeviceFeatures2*: proc (phys: pointer, features: ptr VkPhysicalDeviceFeatures2) {.cdecl, gcsafe, raises: [].}
    enumerateDeviceExtensionProperties*: proc (phys: pointer, layer: cstring, count: ptr uint32,
                                               props: ptr VkExtensionProperties): VkResult {.cdecl, gcsafe, raises: [].}
    createDevice*: proc (phys: pointer, info: ptr VkDeviceCreateInfo, alloc: pointer, device: ptr pointer): VkResult {.cdecl, gcsafe, raises: [].}
    getDeviceProcAddr*: GetDeviceProcAddr

  VulkanDeviceApi* = object
    getDeviceQueue*: proc (device: pointer, family, index: uint32, queue: ptr pointer) {.cdecl, gcsafe, raises: [].}
    deviceWaitIdle*: proc (device: pointer): VkResult {.cdecl, gcsafe, raises: [].}
    createBuffer*: proc (device: pointer, info: ptr VkBufferCreateInfo, alloc: pointer, buffer: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    destroyBuffer*: proc (device: pointer, buffer: uint64, alloc: pointer) {.cdecl, gcsafe, raises: [].}
    getBufferMemoryRequirements*: proc (device: pointer, buffer: uint64, req: ptr VkMemoryRequirements) {.cdecl, gcsafe, raises: [].}
    allocateMemory*: proc (device: pointer, info: ptr VkMemoryAllocateInfo, alloc: pointer, memory: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    freeMemory*: proc (device: pointer, memory: uint64, alloc: pointer) {.cdecl, gcsafe, raises: [].}
    bindBufferMemory*: proc (device: pointer, buffer, memory: uint64, offset: uint64): VkResult {.cdecl, gcsafe, raises: [].}
    mapMemory*: proc (device: pointer, memory: uint64, offset, size: uint64, flags: uint32,
                      data: ptr pointer): VkResult {.cdecl, gcsafe, raises: [].}
    getBufferDeviceAddress*: proc (device: pointer, info: ptr VkBufferDeviceAddressInfo): uint64 {.cdecl, gcsafe, raises: [].}
    createShaderModule*: proc (device: pointer, info: ptr VkShaderModuleCreateInfo, alloc: pointer,
                               module: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    destroyShaderModule*: proc (device: pointer, module: uint64, alloc: pointer) {.cdecl, gcsafe, raises: [].}
    createPipelineLayout*: proc (device: pointer, info: ptr VkPipelineLayoutCreateInfo, alloc: pointer,
                                 layout: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    createComputePipelines*: proc (device: pointer, cache: uint64, count: uint32, infos: ptr VkComputePipelineCreateInfo,
                                   alloc: pointer, pipelines: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    createCommandPool*: proc (device: pointer, info: ptr VkCommandPoolCreateInfo, alloc: pointer,
                              pool: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    allocateCommandBuffers*: proc (device: pointer, info: ptr VkCommandBufferAllocateInfo,
                                   buffers: ptr pointer): VkResult {.cdecl, gcsafe, raises: [].}
    beginCommandBuffer*: proc (cmd: pointer, info: ptr VkCommandBufferBeginInfo): VkResult {.cdecl, gcsafe, raises: [].}
    endCommandBuffer*: proc (cmd: pointer): VkResult {.cdecl, gcsafe, raises: [].}
    resetCommandBuffer*: proc (cmd: pointer, flags: uint32): VkResult {.cdecl, gcsafe, raises: [].}
    cmdBindPipeline*: proc (cmd: pointer, bindPoint: uint32, pipeline: uint64) {.cdecl, gcsafe, raises: [].}
    cmdPushConstants*: proc (cmd: pointer, layout: uint64, stages, offset, size: uint32, values: pointer) {.cdecl, gcsafe, raises: [].}
    cmdDispatch*: proc (cmd: pointer, x, y, z: uint32) {.cdecl, gcsafe, raises: [].}
    cmdPipelineBarrier*: proc (cmd: pointer, srcStages, dstStages, dependency: uint32,
                               memoryCount: uint32, memory: ptr VkMemoryBarrier,
                               bufferCount: uint32, buffers: pointer,
                               imageCount: uint32, images: pointer) {.cdecl, gcsafe, raises: [].}
    createFence*: proc (device: pointer, info: ptr VkFenceCreateInfo, alloc: pointer, fence: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    resetFences*: proc (device: pointer, count: uint32, fences: ptr uint64): VkResult {.cdecl, gcsafe, raises: [].}
    waitForFences*: proc (device: pointer, count: uint32, fences: ptr uint64, waitAll: uint32,
                          timeout: uint64): VkResult {.cdecl, gcsafe, raises: [].}
    queueSubmit*: proc (queue: pointer, count: uint32, submits: ptr VkSubmitInfo, fence: uint64): VkResult {.cdecl, gcsafe, raises: [].}

const
  vulkanPattern = systemDynlib("vulkan",
    # The loader when one is installed, else MoltenVK itself (Homebrew's molten-vk installs no
    # loader); Homebrew's prefix is not on dlopen's default path on Apple silicon.
    macosPath = "(libvulkan.1|libMoltenVK|/opt/homebrew/lib/libvulkan.1|/opt/homebrew/lib/libMoltenVK).dylib",
    # Android ships the loader as libvulkan.so only; other Linux systems version it.
    linuxName = (when defined(android): "libvulkan.so" else: "libvulkan.so(.1|)"),
    windowsName = "vulkan-1.dll")

template bindTo(lookup: untyped, owner: pointer, symbol: string, into: untyped) =
  ## `into` set to the entry point `symbol`, or the enclosing proc returns an error naming it.
  ## The one cast of this module: an address the library returns, read as the entry point's
  ## type (nim-cuda-compute's `ffi/loader` does the same).
  block:
    let address = lookup(owner, cstring(symbol))
    if address.isNil:
      return err("vulkan: no entry point " & symbol)
    into = cast[typeof(into)](address)

var loaded {.threadvar.}: Result[VulkanGlobal, string]
var tried {.threadvar.}: bool

proc load(): Result[VulkanGlobal, string] =
  let lib = loadLibPattern(vulkanPattern)
  if lib.isNil:
    return err("vulkan: cannot load " & vulkanPattern)
  var g: VulkanGlobal
  bindTo(symAddr, lib, "vkGetInstanceProcAddr", g.getInstanceProcAddr)
  bindTo(g.getInstanceProcAddr, nil, "vkCreateInstance", g.createInstance)
  bindTo(g.getInstanceProcAddr, nil, "vkEnumerateInstanceExtensionProperties", g.enumerateInstanceExtensionProperties)
  ok(g)

proc openVulkan*(): Result[VulkanGlobal, string] {.raises: [].} =
  ## The library, loaded once per thread; the same answer on later calls. It is never
  ## unloaded (the device that uses it lives as long as the thread).
  if not tried:
    {.cast(raises: []).}:
      loaded = load()
    tried = true
  loaded

proc instanceApi*(g: VulkanGlobal, instance: pointer): Result[VulkanInstanceApi, string] {.raises: [].} =
  var a: VulkanInstanceApi
  let gipa = g.getInstanceProcAddr
  bindTo(gipa, instance, "vkDestroyInstance", a.destroyInstance)
  bindTo(gipa, instance, "vkEnumeratePhysicalDevices", a.enumeratePhysicalDevices)
  bindTo(gipa, instance, "vkGetPhysicalDeviceProperties", a.getPhysicalDeviceProperties)
  bindTo(gipa, instance, "vkGetPhysicalDeviceQueueFamilyProperties", a.getPhysicalDeviceQueueFamilyProperties)
  bindTo(gipa, instance, "vkGetPhysicalDeviceMemoryProperties", a.getPhysicalDeviceMemoryProperties)
  bindTo(gipa, instance, "vkGetPhysicalDeviceFeatures2", a.getPhysicalDeviceFeatures2)
  bindTo(gipa, instance, "vkGetPhysicalDeviceProperties2", a.getPhysicalDeviceProperties2)
  bindTo(gipa, instance, "vkEnumerateDeviceExtensionProperties", a.enumerateDeviceExtensionProperties)
  bindTo(gipa, instance, "vkCreateDevice", a.createDevice)
  bindTo(gipa, instance, "vkGetDeviceProcAddr", a.getDeviceProcAddr)
  ok(a)

proc deviceApi*(i: VulkanInstanceApi, device: pointer): Result[VulkanDeviceApi, string] {.raises: [].} =
  var d: VulkanDeviceApi
  let gdpa = i.getDeviceProcAddr
  bindTo(gdpa, device, "vkGetDeviceQueue", d.getDeviceQueue)
  bindTo(gdpa, device, "vkDeviceWaitIdle", d.deviceWaitIdle)
  bindTo(gdpa, device, "vkCreateBuffer", d.createBuffer)
  bindTo(gdpa, device, "vkDestroyBuffer", d.destroyBuffer)
  bindTo(gdpa, device, "vkGetBufferMemoryRequirements", d.getBufferMemoryRequirements)
  bindTo(gdpa, device, "vkAllocateMemory", d.allocateMemory)
  bindTo(gdpa, device, "vkFreeMemory", d.freeMemory)
  bindTo(gdpa, device, "vkBindBufferMemory", d.bindBufferMemory)
  bindTo(gdpa, device, "vkMapMemory", d.mapMemory)
  # Core in Vulkan 1.2; a 1.1 device with VK_KHR_buffer_device_address names it with the suffix.
  let addressName = if gdpa(device, "vkGetBufferDeviceAddress").isNil: "vkGetBufferDeviceAddressKHR"
                    else: "vkGetBufferDeviceAddress"
  bindTo(gdpa, device, addressName, d.getBufferDeviceAddress)
  bindTo(gdpa, device, "vkCreateShaderModule", d.createShaderModule)
  bindTo(gdpa, device, "vkDestroyShaderModule", d.destroyShaderModule)
  bindTo(gdpa, device, "vkCreatePipelineLayout", d.createPipelineLayout)
  bindTo(gdpa, device, "vkCreateComputePipelines", d.createComputePipelines)
  bindTo(gdpa, device, "vkCreateCommandPool", d.createCommandPool)
  bindTo(gdpa, device, "vkAllocateCommandBuffers", d.allocateCommandBuffers)
  bindTo(gdpa, device, "vkBeginCommandBuffer", d.beginCommandBuffer)
  bindTo(gdpa, device, "vkEndCommandBuffer", d.endCommandBuffer)
  bindTo(gdpa, device, "vkResetCommandBuffer", d.resetCommandBuffer)
  bindTo(gdpa, device, "vkCmdBindPipeline", d.cmdBindPipeline)
  bindTo(gdpa, device, "vkCmdPushConstants", d.cmdPushConstants)
  bindTo(gdpa, device, "vkCmdDispatch", d.cmdDispatch)
  bindTo(gdpa, device, "vkCmdPipelineBarrier", d.cmdPipelineBarrier)
  bindTo(gdpa, device, "vkCreateFence", d.createFence)
  bindTo(gdpa, device, "vkResetFences", d.resetFences)
  bindTo(gdpa, device, "vkWaitForFences", d.waitForFences)
  bindTo(gdpa, device, "vkQueueSubmit", d.queueSubmit)
  ok(d)

proc libraryPattern*(): string {.raises: [].} =
  ## The names tried, for messages and for the test that they come from `systemDynlib`.
  vulkanPattern
