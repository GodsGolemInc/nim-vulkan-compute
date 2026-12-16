## I test: the Vulkan structures of `vk/api` against `vulkan_core.h`.
## Each structure is declared again below as the header's type (`importc`), field for field,
## and the C compiler answers its size and every field's offset; they must equal the Nim ones.
## Runs where the Vulkan headers are (Homebrew's vulkan-headers on macOS, the NDK's sysroot on
## Android).

import std/unittest
import nim_vulkan_compute/vk/api

when defined(macosx):
  {.passC: "-I/opt/homebrew/include".}

type
  CVkApplicationInfo {.importc: "VkApplicationInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    pApplicationName: cstring
    applicationVersion: uint32
    pEngineName: cstring
    engineVersion: uint32
    apiVersion: uint32
  CVkInstanceCreateInfo {.importc: "VkInstanceCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    pApplicationInfo: pointer
    enabledLayerCount: uint32
    ppEnabledLayerNames: cstringArray
    enabledExtensionCount: uint32
    ppEnabledExtensionNames: cstringArray
  CVkDeviceQueueCreateInfo {.importc: "VkDeviceQueueCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    queueFamilyIndex: uint32
    queueCount: uint32
    pQueuePriorities: pointer
  CVkDeviceCreateInfo {.importc: "VkDeviceCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    queueCreateInfoCount: uint32
    pQueueCreateInfos: pointer
    enabledLayerCount: uint32
    ppEnabledLayerNames: cstringArray
    enabledExtensionCount: uint32
    ppEnabledExtensionNames: cstringArray
    pEnabledFeatures: pointer
  CVkSubmitInfo {.importc: "VkSubmitInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    waitSemaphoreCount: uint32
    pWaitSemaphores: pointer
    pWaitDstStageMask: pointer
    commandBufferCount: uint32
    pCommandBuffers: pointer
    signalSemaphoreCount: uint32
    pSignalSemaphores: pointer
  CVkMemoryAllocateInfo {.importc: "VkMemoryAllocateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    allocationSize: uint64
    memoryTypeIndex: uint32
  CVkFenceCreateInfo {.importc: "VkFenceCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
  CVkBufferCreateInfo {.importc: "VkBufferCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    size: uint64
    usage: uint32
    sharingMode: int32
    queueFamilyIndexCount: uint32
    pQueueFamilyIndices: pointer
  CVkShaderModuleCreateInfo {.importc: "VkShaderModuleCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    codeSize: csize_t
    pCode: pointer
  CVkPipelineShaderStageCreateInfo {.importc: "VkPipelineShaderStageCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    stage: int32
    module: uint64
    pName: cstring
    pSpecializationInfo: pointer
  CVkComputePipelineCreateInfo {.importc: "VkComputePipelineCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    stage: VkPipelineShaderStageCreateInfo
    layout: uint64
    basePipelineHandle: uint64
    basePipelineIndex: int32
  CVkPipelineLayoutCreateInfo {.importc: "VkPipelineLayoutCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    setLayoutCount: uint32
    pSetLayouts: pointer
    pushConstantRangeCount: uint32
    pPushConstantRanges: pointer
  CVkPushConstantRange {.importc: "VkPushConstantRange", header: "<vulkan/vulkan_core.h>".} = object
    stageFlags: uint32
    offset: uint32
    size: uint32
  CVkCommandPoolCreateInfo {.importc: "VkCommandPoolCreateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    queueFamilyIndex: uint32
  CVkCommandBufferAllocateInfo {.importc: "VkCommandBufferAllocateInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    commandPool: uint64
    level: int32
    commandBufferCount: uint32
  CVkCommandBufferBeginInfo {.importc: "VkCommandBufferBeginInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    pInheritanceInfo: pointer
  CVkMemoryBarrier {.importc: "VkMemoryBarrier", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    srcAccessMask: uint32
    dstAccessMask: uint32
  CVkPhysicalDeviceFeatures {.importc: "VkPhysicalDeviceFeatures", header: "<vulkan/vulkan_core.h>".} = object
    robustBufferAccess: uint32
    fullDrawIndexUint32: uint32
    imageCubeArray: uint32
    independentBlend: uint32
    geometryShader: uint32
    tessellationShader: uint32
    sampleRateShading: uint32
    dualSrcBlend: uint32
    logicOp: uint32
    multiDrawIndirect: uint32
    drawIndirectFirstInstance: uint32
    depthClamp: uint32
    depthBiasClamp: uint32
    fillModeNonSolid: uint32
    depthBounds: uint32
    wideLines: uint32
    largePoints: uint32
    alphaToOne: uint32
    multiViewport: uint32
    samplerAnisotropy: uint32
    textureCompressionETC2: uint32
    textureCompressionASTC_LDR: uint32
    textureCompressionBC: uint32
    occlusionQueryPrecise: uint32
    pipelineStatisticsQuery: uint32
    vertexPipelineStoresAndAtomics: uint32
    fragmentStoresAndAtomics: uint32
    shaderTessellationAndGeometryPointSize: uint32
    shaderImageGatherExtended: uint32
    shaderStorageImageExtendedFormats: uint32
    shaderStorageImageMultisample: uint32
    shaderStorageImageReadWithoutFormat: uint32
    shaderStorageImageWriteWithoutFormat: uint32
    shaderUniformBufferArrayDynamicIndexing: uint32
    shaderSampledImageArrayDynamicIndexing: uint32
    shaderStorageBufferArrayDynamicIndexing: uint32
    shaderStorageImageArrayDynamicIndexing: uint32
    shaderClipDistance: uint32
    shaderCullDistance: uint32
    shaderFloat64: uint32
    shaderInt64: uint32
    shaderInt16: uint32
    shaderResourceResidency: uint32
    shaderResourceMinLod: uint32
    sparseBinding: uint32
    sparseResidencyBuffer: uint32
    sparseResidencyImage2D: uint32
    sparseResidencyImage3D: uint32
    sparseResidency2Samples: uint32
    sparseResidency4Samples: uint32
    sparseResidency8Samples: uint32
    sparseResidency16Samples: uint32
    sparseResidencyAliased: uint32
    variableMultisampleRate: uint32
    inheritedQueries: uint32
  CVkPhysicalDeviceFeatures2 {.importc: "VkPhysicalDeviceFeatures2", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    features: VkPhysicalDeviceFeatures
  CVkPhysicalDeviceBufferDeviceAddressFeatures {.importc: "VkPhysicalDeviceBufferDeviceAddressFeatures", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    bufferDeviceAddress: uint32
    bufferDeviceAddressCaptureReplay: uint32
    bufferDeviceAddressMultiDevice: uint32
  CVkPhysicalDeviceScalarBlockLayoutFeatures {.importc: "VkPhysicalDeviceScalarBlockLayoutFeatures", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    scalarBlockLayout: uint32
  CVkPhysicalDevice8BitStorageFeatures {.importc: "VkPhysicalDevice8BitStorageFeatures", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    storageBuffer8BitAccess: uint32
    uniformAndStorageBuffer8BitAccess: uint32
    storagePushConstant8: uint32
  CVkPhysicalDevice16BitStorageFeatures {.importc: "VkPhysicalDevice16BitStorageFeatures", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    storageBuffer16BitAccess: uint32
    uniformAndStorageBuffer16BitAccess: uint32
    storagePushConstant16: uint32
    storageInputOutput16: uint32
  CVkPhysicalDeviceShaderFloat16Int8Features {.importc: "VkPhysicalDeviceShaderFloat16Int8Features", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    shaderFloat16: uint32
    shaderInt8: uint32
  CVkMemoryAllocateFlagsInfo {.importc: "VkMemoryAllocateFlagsInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    flags: uint32
    deviceMask: uint32
  CVkBufferDeviceAddressInfo {.importc: "VkBufferDeviceAddressInfo", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    buffer: uint64
  CVkExtensionProperties {.importc: "VkExtensionProperties", header: "<vulkan/vulkan_core.h>".} = object
    extensionName: array[256, char]
    specVersion: uint32
  CVkPhysicalDeviceLimits {.importc: "VkPhysicalDeviceLimits", header: "<vulkan/vulkan_core.h>".} = object
    maxImageDimension1D: uint32
    maxImageDimension2D: uint32
    maxImageDimension3D: uint32
    maxImageDimensionCube: uint32
    maxImageArrayLayers: uint32
    maxTexelBufferElements: uint32
    maxUniformBufferRange: uint32
    maxStorageBufferRange: uint32
    maxPushConstantsSize: uint32
    maxMemoryAllocationCount: uint32
    maxSamplerAllocationCount: uint32
    bufferImageGranularity: uint64
    sparseAddressSpaceSize: uint64
    maxBoundDescriptorSets: uint32
    maxPerStageDescriptorSamplers: uint32
    maxPerStageDescriptorUniformBuffers: uint32
    maxPerStageDescriptorStorageBuffers: uint32
    maxPerStageDescriptorSampledImages: uint32
    maxPerStageDescriptorStorageImages: uint32
    maxPerStageDescriptorInputAttachments: uint32
    maxPerStageResources: uint32
    maxDescriptorSetSamplers: uint32
    maxDescriptorSetUniformBuffers: uint32
    maxDescriptorSetUniformBuffersDynamic: uint32
    maxDescriptorSetStorageBuffers: uint32
    maxDescriptorSetStorageBuffersDynamic: uint32
    maxDescriptorSetSampledImages: uint32
    maxDescriptorSetStorageImages: uint32
    maxDescriptorSetInputAttachments: uint32
    maxVertexInputAttributes: uint32
    maxVertexInputBindings: uint32
    maxVertexInputAttributeOffset: uint32
    maxVertexInputBindingStride: uint32
    maxVertexOutputComponents: uint32
    maxTessellationGenerationLevel: uint32
    maxTessellationPatchSize: uint32
    maxTessellationControlPerVertexInputComponents: uint32
    maxTessellationControlPerVertexOutputComponents: uint32
    maxTessellationControlPerPatchOutputComponents: uint32
    maxTessellationControlTotalOutputComponents: uint32
    maxTessellationEvaluationInputComponents: uint32
    maxTessellationEvaluationOutputComponents: uint32
    maxGeometryShaderInvocations: uint32
    maxGeometryInputComponents: uint32
    maxGeometryOutputComponents: uint32
    maxGeometryOutputVertices: uint32
    maxGeometryTotalOutputComponents: uint32
    maxFragmentInputComponents: uint32
    maxFragmentOutputAttachments: uint32
    maxFragmentDualSrcAttachments: uint32
    maxFragmentCombinedOutputResources: uint32
    maxComputeSharedMemorySize: uint32
    maxComputeWorkGroupCount: array[3, uint32]
    maxComputeWorkGroupInvocations: uint32
    maxComputeWorkGroupSize: array[3, uint32]
    subPixelPrecisionBits: uint32
    subTexelPrecisionBits: uint32
    mipmapPrecisionBits: uint32
    maxDrawIndexedIndexValue: uint32
    maxDrawIndirectCount: uint32
    maxSamplerLodBias: float32
    maxSamplerAnisotropy: float32
    maxViewports: uint32
    maxViewportDimensions: array[2, uint32]
    viewportBoundsRange: array[2, float32]
    viewportSubPixelBits: uint32
    minMemoryMapAlignment: csize_t
    minTexelBufferOffsetAlignment: uint64
    minUniformBufferOffsetAlignment: uint64
    minStorageBufferOffsetAlignment: uint64
    minTexelOffset: int32
    maxTexelOffset: uint32
    minTexelGatherOffset: int32
    maxTexelGatherOffset: uint32
    minInterpolationOffset: float32
    maxInterpolationOffset: float32
    subPixelInterpolationOffsetBits: uint32
    maxFramebufferWidth: uint32
    maxFramebufferHeight: uint32
    maxFramebufferLayers: uint32
    framebufferColorSampleCounts: uint32
    framebufferDepthSampleCounts: uint32
    framebufferStencilSampleCounts: uint32
    framebufferNoAttachmentsSampleCounts: uint32
    maxColorAttachments: uint32
    sampledImageColorSampleCounts: uint32
    sampledImageIntegerSampleCounts: uint32
    sampledImageDepthSampleCounts: uint32
    sampledImageStencilSampleCounts: uint32
    storageImageSampleCounts: uint32
    maxSampleMaskWords: uint32
    timestampComputeAndGraphics: uint32
    timestampPeriod: float32
    maxClipDistances: uint32
    maxCullDistances: uint32
    maxCombinedClipAndCullDistances: uint32
    discreteQueuePriorities: uint32
    pointSizeRange: array[2, float32]
    lineWidthRange: array[2, float32]
    pointSizeGranularity: float32
    lineWidthGranularity: float32
    strictLines: uint32
    standardSampleLocations: uint32
    optimalBufferCopyOffsetAlignment: uint64
    optimalBufferCopyRowPitchAlignment: uint64
    nonCoherentAtomSize: uint64
  CVkPhysicalDeviceSparseProperties {.importc: "VkPhysicalDeviceSparseProperties", header: "<vulkan/vulkan_core.h>".} = object
    residencyStandard2DBlockShape: uint32
    residencyStandard2DMultisampleBlockShape: uint32
    residencyStandard3DBlockShape: uint32
    residencyAlignedMipSize: uint32
    residencyNonResidentStrict: uint32
  CVkPhysicalDeviceProperties {.importc: "VkPhysicalDeviceProperties", header: "<vulkan/vulkan_core.h>".} = object
    apiVersion: uint32
    driverVersion: uint32
    vendorID: uint32
    deviceID: uint32
    deviceType: int32
    deviceName: array[256, char]
    pipelineCacheUUID: array[16, uint8]
    limits: VkPhysicalDeviceLimits
    sparseProperties: VkPhysicalDeviceSparseProperties
  CVkExtent3D {.importc: "VkExtent3D", header: "<vulkan/vulkan_core.h>".} = object
    width: uint32
    height: uint32
    depth: uint32
  CVkQueueFamilyProperties {.importc: "VkQueueFamilyProperties", header: "<vulkan/vulkan_core.h>".} = object
    queueFlags: uint32
    queueCount: uint32
    timestampValidBits: uint32
    minImageTransferGranularity: VkExtent3D
  CVkMemoryRequirements {.importc: "VkMemoryRequirements", header: "<vulkan/vulkan_core.h>".} = object
    size: uint64
    alignment: uint64
    memoryTypeBits: uint32
  CVkMemoryType {.importc: "VkMemoryType", header: "<vulkan/vulkan_core.h>".} = object
    propertyFlags: uint32
    heapIndex: uint32
  CVkMemoryHeap {.importc: "VkMemoryHeap", header: "<vulkan/vulkan_core.h>".} = object
    size: uint64
    flags: uint32
  CVkPhysicalDeviceMemoryProperties {.importc: "VkPhysicalDeviceMemoryProperties", header: "<vulkan/vulkan_core.h>".} = object
    memoryTypeCount: uint32
    memoryTypes: array[32, VkMemoryType]
    memoryHeapCount: uint32
    memoryHeaps: array[16, VkMemoryHeap]
  CVkPhysicalDeviceFloatControlsProperties {.importc: "VkPhysicalDeviceFloatControlsProperties", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    denormBehaviorIndependence: int32
    roundingModeIndependence: int32
    shaderSignedZeroInfNanPreserveFloat16: uint32
    shaderSignedZeroInfNanPreserveFloat32: uint32
    shaderSignedZeroInfNanPreserveFloat64: uint32
    shaderDenormPreserveFloat16: uint32
    shaderDenormPreserveFloat32: uint32
    shaderDenormPreserveFloat64: uint32
    shaderDenormFlushToZeroFloat16: uint32
    shaderDenormFlushToZeroFloat32: uint32
    shaderDenormFlushToZeroFloat64: uint32
    shaderRoundingModeRTEFloat16: uint32
    shaderRoundingModeRTEFloat32: uint32
    shaderRoundingModeRTEFloat64: uint32
    shaderRoundingModeRTZFloat16: uint32
    shaderRoundingModeRTZFloat32: uint32
    shaderRoundingModeRTZFloat64: uint32
  CVkPhysicalDeviceProperties2 {.importc: "VkPhysicalDeviceProperties2", header: "<vulkan/vulkan_core.h>".} = object
    sType: int32
    pNext: pointer
    properties: VkPhysicalDeviceProperties

suite "VKC-09: the Vulkan structures are the header's":
  # SPEC: VKC-09
  test "Given vulkan_core.h When each structure the device uses is compared Then its size and every field offset agree":
    checkpoint "VkApplicationInfo"
    check sizeof(VkApplicationInfo) == sizeof(CVkApplicationInfo)
    check offsetOf(VkApplicationInfo, sType) == offsetOf(CVkApplicationInfo, sType)
    check offsetOf(VkApplicationInfo, pNext) == offsetOf(CVkApplicationInfo, pNext)
    check offsetOf(VkApplicationInfo, pApplicationName) == offsetOf(CVkApplicationInfo, pApplicationName)
    check offsetOf(VkApplicationInfo, applicationVersion) == offsetOf(CVkApplicationInfo, applicationVersion)
    check offsetOf(VkApplicationInfo, pEngineName) == offsetOf(CVkApplicationInfo, pEngineName)
    check offsetOf(VkApplicationInfo, engineVersion) == offsetOf(CVkApplicationInfo, engineVersion)
    check offsetOf(VkApplicationInfo, apiVersion) == offsetOf(CVkApplicationInfo, apiVersion)
    checkpoint "VkInstanceCreateInfo"
    check sizeof(VkInstanceCreateInfo) == sizeof(CVkInstanceCreateInfo)
    check offsetOf(VkInstanceCreateInfo, sType) == offsetOf(CVkInstanceCreateInfo, sType)
    check offsetOf(VkInstanceCreateInfo, pNext) == offsetOf(CVkInstanceCreateInfo, pNext)
    check offsetOf(VkInstanceCreateInfo, flags) == offsetOf(CVkInstanceCreateInfo, flags)
    check offsetOf(VkInstanceCreateInfo, pApplicationInfo) == offsetOf(CVkInstanceCreateInfo, pApplicationInfo)
    check offsetOf(VkInstanceCreateInfo, enabledLayerCount) == offsetOf(CVkInstanceCreateInfo, enabledLayerCount)
    check offsetOf(VkInstanceCreateInfo, ppEnabledLayerNames) == offsetOf(CVkInstanceCreateInfo, ppEnabledLayerNames)
    check offsetOf(VkInstanceCreateInfo, enabledExtensionCount) == offsetOf(CVkInstanceCreateInfo, enabledExtensionCount)
    check offsetOf(VkInstanceCreateInfo, ppEnabledExtensionNames) == offsetOf(CVkInstanceCreateInfo, ppEnabledExtensionNames)
    checkpoint "VkDeviceQueueCreateInfo"
    check sizeof(VkDeviceQueueCreateInfo) == sizeof(CVkDeviceQueueCreateInfo)
    check offsetOf(VkDeviceQueueCreateInfo, sType) == offsetOf(CVkDeviceQueueCreateInfo, sType)
    check offsetOf(VkDeviceQueueCreateInfo, pNext) == offsetOf(CVkDeviceQueueCreateInfo, pNext)
    check offsetOf(VkDeviceQueueCreateInfo, flags) == offsetOf(CVkDeviceQueueCreateInfo, flags)
    check offsetOf(VkDeviceQueueCreateInfo, queueFamilyIndex) == offsetOf(CVkDeviceQueueCreateInfo, queueFamilyIndex)
    check offsetOf(VkDeviceQueueCreateInfo, queueCount) == offsetOf(CVkDeviceQueueCreateInfo, queueCount)
    check offsetOf(VkDeviceQueueCreateInfo, pQueuePriorities) == offsetOf(CVkDeviceQueueCreateInfo, pQueuePriorities)
    checkpoint "VkDeviceCreateInfo"
    check sizeof(VkDeviceCreateInfo) == sizeof(CVkDeviceCreateInfo)
    check offsetOf(VkDeviceCreateInfo, sType) == offsetOf(CVkDeviceCreateInfo, sType)
    check offsetOf(VkDeviceCreateInfo, pNext) == offsetOf(CVkDeviceCreateInfo, pNext)
    check offsetOf(VkDeviceCreateInfo, flags) == offsetOf(CVkDeviceCreateInfo, flags)
    check offsetOf(VkDeviceCreateInfo, queueCreateInfoCount) == offsetOf(CVkDeviceCreateInfo, queueCreateInfoCount)
    check offsetOf(VkDeviceCreateInfo, pQueueCreateInfos) == offsetOf(CVkDeviceCreateInfo, pQueueCreateInfos)
    check offsetOf(VkDeviceCreateInfo, enabledLayerCount) == offsetOf(CVkDeviceCreateInfo, enabledLayerCount)
    check offsetOf(VkDeviceCreateInfo, ppEnabledLayerNames) == offsetOf(CVkDeviceCreateInfo, ppEnabledLayerNames)
    check offsetOf(VkDeviceCreateInfo, enabledExtensionCount) == offsetOf(CVkDeviceCreateInfo, enabledExtensionCount)
    check offsetOf(VkDeviceCreateInfo, ppEnabledExtensionNames) == offsetOf(CVkDeviceCreateInfo, ppEnabledExtensionNames)
    check offsetOf(VkDeviceCreateInfo, pEnabledFeatures) == offsetOf(CVkDeviceCreateInfo, pEnabledFeatures)
    checkpoint "VkSubmitInfo"
    check sizeof(VkSubmitInfo) == sizeof(CVkSubmitInfo)
    check offsetOf(VkSubmitInfo, sType) == offsetOf(CVkSubmitInfo, sType)
    check offsetOf(VkSubmitInfo, pNext) == offsetOf(CVkSubmitInfo, pNext)
    check offsetOf(VkSubmitInfo, waitSemaphoreCount) == offsetOf(CVkSubmitInfo, waitSemaphoreCount)
    check offsetOf(VkSubmitInfo, pWaitSemaphores) == offsetOf(CVkSubmitInfo, pWaitSemaphores)
    check offsetOf(VkSubmitInfo, pWaitDstStageMask) == offsetOf(CVkSubmitInfo, pWaitDstStageMask)
    check offsetOf(VkSubmitInfo, commandBufferCount) == offsetOf(CVkSubmitInfo, commandBufferCount)
    check offsetOf(VkSubmitInfo, pCommandBuffers) == offsetOf(CVkSubmitInfo, pCommandBuffers)
    check offsetOf(VkSubmitInfo, signalSemaphoreCount) == offsetOf(CVkSubmitInfo, signalSemaphoreCount)
    check offsetOf(VkSubmitInfo, pSignalSemaphores) == offsetOf(CVkSubmitInfo, pSignalSemaphores)
    checkpoint "VkMemoryAllocateInfo"
    check sizeof(VkMemoryAllocateInfo) == sizeof(CVkMemoryAllocateInfo)
    check offsetOf(VkMemoryAllocateInfo, sType) == offsetOf(CVkMemoryAllocateInfo, sType)
    check offsetOf(VkMemoryAllocateInfo, pNext) == offsetOf(CVkMemoryAllocateInfo, pNext)
    check offsetOf(VkMemoryAllocateInfo, allocationSize) == offsetOf(CVkMemoryAllocateInfo, allocationSize)
    check offsetOf(VkMemoryAllocateInfo, memoryTypeIndex) == offsetOf(CVkMemoryAllocateInfo, memoryTypeIndex)
    checkpoint "VkFenceCreateInfo"
    check sizeof(VkFenceCreateInfo) == sizeof(CVkFenceCreateInfo)
    check offsetOf(VkFenceCreateInfo, sType) == offsetOf(CVkFenceCreateInfo, sType)
    check offsetOf(VkFenceCreateInfo, pNext) == offsetOf(CVkFenceCreateInfo, pNext)
    check offsetOf(VkFenceCreateInfo, flags) == offsetOf(CVkFenceCreateInfo, flags)
    checkpoint "VkBufferCreateInfo"
    check sizeof(VkBufferCreateInfo) == sizeof(CVkBufferCreateInfo)
    check offsetOf(VkBufferCreateInfo, sType) == offsetOf(CVkBufferCreateInfo, sType)
    check offsetOf(VkBufferCreateInfo, pNext) == offsetOf(CVkBufferCreateInfo, pNext)
    check offsetOf(VkBufferCreateInfo, flags) == offsetOf(CVkBufferCreateInfo, flags)
    check offsetOf(VkBufferCreateInfo, size) == offsetOf(CVkBufferCreateInfo, size)
    check offsetOf(VkBufferCreateInfo, usage) == offsetOf(CVkBufferCreateInfo, usage)
    check offsetOf(VkBufferCreateInfo, sharingMode) == offsetOf(CVkBufferCreateInfo, sharingMode)
    check offsetOf(VkBufferCreateInfo, queueFamilyIndexCount) == offsetOf(CVkBufferCreateInfo, queueFamilyIndexCount)
    check offsetOf(VkBufferCreateInfo, pQueueFamilyIndices) == offsetOf(CVkBufferCreateInfo, pQueueFamilyIndices)
    checkpoint "VkShaderModuleCreateInfo"
    check sizeof(VkShaderModuleCreateInfo) == sizeof(CVkShaderModuleCreateInfo)
    check offsetOf(VkShaderModuleCreateInfo, sType) == offsetOf(CVkShaderModuleCreateInfo, sType)
    check offsetOf(VkShaderModuleCreateInfo, pNext) == offsetOf(CVkShaderModuleCreateInfo, pNext)
    check offsetOf(VkShaderModuleCreateInfo, flags) == offsetOf(CVkShaderModuleCreateInfo, flags)
    check offsetOf(VkShaderModuleCreateInfo, codeSize) == offsetOf(CVkShaderModuleCreateInfo, codeSize)
    check offsetOf(VkShaderModuleCreateInfo, pCode) == offsetOf(CVkShaderModuleCreateInfo, pCode)
    checkpoint "VkPipelineShaderStageCreateInfo"
    check sizeof(VkPipelineShaderStageCreateInfo) == sizeof(CVkPipelineShaderStageCreateInfo)
    check offsetOf(VkPipelineShaderStageCreateInfo, sType) == offsetOf(CVkPipelineShaderStageCreateInfo, sType)
    check offsetOf(VkPipelineShaderStageCreateInfo, pNext) == offsetOf(CVkPipelineShaderStageCreateInfo, pNext)
    check offsetOf(VkPipelineShaderStageCreateInfo, flags) == offsetOf(CVkPipelineShaderStageCreateInfo, flags)
    check offsetOf(VkPipelineShaderStageCreateInfo, stage) == offsetOf(CVkPipelineShaderStageCreateInfo, stage)
    check offsetOf(VkPipelineShaderStageCreateInfo, module) == offsetOf(CVkPipelineShaderStageCreateInfo, module)
    check offsetOf(VkPipelineShaderStageCreateInfo, pName) == offsetOf(CVkPipelineShaderStageCreateInfo, pName)
    check offsetOf(VkPipelineShaderStageCreateInfo, pSpecializationInfo) == offsetOf(CVkPipelineShaderStageCreateInfo, pSpecializationInfo)
    checkpoint "VkComputePipelineCreateInfo"
    check sizeof(VkComputePipelineCreateInfo) == sizeof(CVkComputePipelineCreateInfo)
    check offsetOf(VkComputePipelineCreateInfo, sType) == offsetOf(CVkComputePipelineCreateInfo, sType)
    check offsetOf(VkComputePipelineCreateInfo, pNext) == offsetOf(CVkComputePipelineCreateInfo, pNext)
    check offsetOf(VkComputePipelineCreateInfo, flags) == offsetOf(CVkComputePipelineCreateInfo, flags)
    check offsetOf(VkComputePipelineCreateInfo, stage) == offsetOf(CVkComputePipelineCreateInfo, stage)
    check offsetOf(VkComputePipelineCreateInfo, layout) == offsetOf(CVkComputePipelineCreateInfo, layout)
    check offsetOf(VkComputePipelineCreateInfo, basePipelineHandle) == offsetOf(CVkComputePipelineCreateInfo, basePipelineHandle)
    check offsetOf(VkComputePipelineCreateInfo, basePipelineIndex) == offsetOf(CVkComputePipelineCreateInfo, basePipelineIndex)
    checkpoint "VkPipelineLayoutCreateInfo"
    check sizeof(VkPipelineLayoutCreateInfo) == sizeof(CVkPipelineLayoutCreateInfo)
    check offsetOf(VkPipelineLayoutCreateInfo, sType) == offsetOf(CVkPipelineLayoutCreateInfo, sType)
    check offsetOf(VkPipelineLayoutCreateInfo, pNext) == offsetOf(CVkPipelineLayoutCreateInfo, pNext)
    check offsetOf(VkPipelineLayoutCreateInfo, flags) == offsetOf(CVkPipelineLayoutCreateInfo, flags)
    check offsetOf(VkPipelineLayoutCreateInfo, setLayoutCount) == offsetOf(CVkPipelineLayoutCreateInfo, setLayoutCount)
    check offsetOf(VkPipelineLayoutCreateInfo, pSetLayouts) == offsetOf(CVkPipelineLayoutCreateInfo, pSetLayouts)
    check offsetOf(VkPipelineLayoutCreateInfo, pushConstantRangeCount) == offsetOf(CVkPipelineLayoutCreateInfo, pushConstantRangeCount)
    check offsetOf(VkPipelineLayoutCreateInfo, pPushConstantRanges) == offsetOf(CVkPipelineLayoutCreateInfo, pPushConstantRanges)
    checkpoint "VkPushConstantRange"
    check sizeof(VkPushConstantRange) == sizeof(CVkPushConstantRange)
    check offsetOf(VkPushConstantRange, stageFlags) == offsetOf(CVkPushConstantRange, stageFlags)
    check offsetOf(VkPushConstantRange, offset) == offsetOf(CVkPushConstantRange, offset)
    check offsetOf(VkPushConstantRange, size) == offsetOf(CVkPushConstantRange, size)
    checkpoint "VkCommandPoolCreateInfo"
    check sizeof(VkCommandPoolCreateInfo) == sizeof(CVkCommandPoolCreateInfo)
    check offsetOf(VkCommandPoolCreateInfo, sType) == offsetOf(CVkCommandPoolCreateInfo, sType)
    check offsetOf(VkCommandPoolCreateInfo, pNext) == offsetOf(CVkCommandPoolCreateInfo, pNext)
    check offsetOf(VkCommandPoolCreateInfo, flags) == offsetOf(CVkCommandPoolCreateInfo, flags)
    check offsetOf(VkCommandPoolCreateInfo, queueFamilyIndex) == offsetOf(CVkCommandPoolCreateInfo, queueFamilyIndex)
    checkpoint "VkCommandBufferAllocateInfo"
    check sizeof(VkCommandBufferAllocateInfo) == sizeof(CVkCommandBufferAllocateInfo)
    check offsetOf(VkCommandBufferAllocateInfo, sType) == offsetOf(CVkCommandBufferAllocateInfo, sType)
    check offsetOf(VkCommandBufferAllocateInfo, pNext) == offsetOf(CVkCommandBufferAllocateInfo, pNext)
    check offsetOf(VkCommandBufferAllocateInfo, commandPool) == offsetOf(CVkCommandBufferAllocateInfo, commandPool)
    check offsetOf(VkCommandBufferAllocateInfo, level) == offsetOf(CVkCommandBufferAllocateInfo, level)
    check offsetOf(VkCommandBufferAllocateInfo, commandBufferCount) == offsetOf(CVkCommandBufferAllocateInfo, commandBufferCount)
    checkpoint "VkCommandBufferBeginInfo"
    check sizeof(VkCommandBufferBeginInfo) == sizeof(CVkCommandBufferBeginInfo)
    check offsetOf(VkCommandBufferBeginInfo, sType) == offsetOf(CVkCommandBufferBeginInfo, sType)
    check offsetOf(VkCommandBufferBeginInfo, pNext) == offsetOf(CVkCommandBufferBeginInfo, pNext)
    check offsetOf(VkCommandBufferBeginInfo, flags) == offsetOf(CVkCommandBufferBeginInfo, flags)
    check offsetOf(VkCommandBufferBeginInfo, pInheritanceInfo) == offsetOf(CVkCommandBufferBeginInfo, pInheritanceInfo)
    checkpoint "VkMemoryBarrier"
    check sizeof(VkMemoryBarrier) == sizeof(CVkMemoryBarrier)
    check offsetOf(VkMemoryBarrier, sType) == offsetOf(CVkMemoryBarrier, sType)
    check offsetOf(VkMemoryBarrier, pNext) == offsetOf(CVkMemoryBarrier, pNext)
    check offsetOf(VkMemoryBarrier, srcAccessMask) == offsetOf(CVkMemoryBarrier, srcAccessMask)
    check offsetOf(VkMemoryBarrier, dstAccessMask) == offsetOf(CVkMemoryBarrier, dstAccessMask)
    checkpoint "VkPhysicalDeviceFeatures"
    check sizeof(VkPhysicalDeviceFeatures) == sizeof(CVkPhysicalDeviceFeatures)
    check offsetOf(VkPhysicalDeviceFeatures, robustBufferAccess) == offsetOf(CVkPhysicalDeviceFeatures, robustBufferAccess)
    check offsetOf(VkPhysicalDeviceFeatures, fullDrawIndexUint32) == offsetOf(CVkPhysicalDeviceFeatures, fullDrawIndexUint32)
    check offsetOf(VkPhysicalDeviceFeatures, imageCubeArray) == offsetOf(CVkPhysicalDeviceFeatures, imageCubeArray)
    check offsetOf(VkPhysicalDeviceFeatures, independentBlend) == offsetOf(CVkPhysicalDeviceFeatures, independentBlend)
    check offsetOf(VkPhysicalDeviceFeatures, geometryShader) == offsetOf(CVkPhysicalDeviceFeatures, geometryShader)
    check offsetOf(VkPhysicalDeviceFeatures, tessellationShader) == offsetOf(CVkPhysicalDeviceFeatures, tessellationShader)
    check offsetOf(VkPhysicalDeviceFeatures, sampleRateShading) == offsetOf(CVkPhysicalDeviceFeatures, sampleRateShading)
    check offsetOf(VkPhysicalDeviceFeatures, dualSrcBlend) == offsetOf(CVkPhysicalDeviceFeatures, dualSrcBlend)
    check offsetOf(VkPhysicalDeviceFeatures, logicOp) == offsetOf(CVkPhysicalDeviceFeatures, logicOp)
    check offsetOf(VkPhysicalDeviceFeatures, multiDrawIndirect) == offsetOf(CVkPhysicalDeviceFeatures, multiDrawIndirect)
    check offsetOf(VkPhysicalDeviceFeatures, drawIndirectFirstInstance) == offsetOf(CVkPhysicalDeviceFeatures, drawIndirectFirstInstance)
    check offsetOf(VkPhysicalDeviceFeatures, depthClamp) == offsetOf(CVkPhysicalDeviceFeatures, depthClamp)
    check offsetOf(VkPhysicalDeviceFeatures, depthBiasClamp) == offsetOf(CVkPhysicalDeviceFeatures, depthBiasClamp)
    check offsetOf(VkPhysicalDeviceFeatures, fillModeNonSolid) == offsetOf(CVkPhysicalDeviceFeatures, fillModeNonSolid)
    check offsetOf(VkPhysicalDeviceFeatures, depthBounds) == offsetOf(CVkPhysicalDeviceFeatures, depthBounds)
    check offsetOf(VkPhysicalDeviceFeatures, wideLines) == offsetOf(CVkPhysicalDeviceFeatures, wideLines)
    check offsetOf(VkPhysicalDeviceFeatures, largePoints) == offsetOf(CVkPhysicalDeviceFeatures, largePoints)
    check offsetOf(VkPhysicalDeviceFeatures, alphaToOne) == offsetOf(CVkPhysicalDeviceFeatures, alphaToOne)
    check offsetOf(VkPhysicalDeviceFeatures, multiViewport) == offsetOf(CVkPhysicalDeviceFeatures, multiViewport)
    check offsetOf(VkPhysicalDeviceFeatures, samplerAnisotropy) == offsetOf(CVkPhysicalDeviceFeatures, samplerAnisotropy)
    check offsetOf(VkPhysicalDeviceFeatures, textureCompressionETC2) == offsetOf(CVkPhysicalDeviceFeatures, textureCompressionETC2)
    check offsetOf(VkPhysicalDeviceFeatures, textureCompressionASTC_LDR) == offsetOf(CVkPhysicalDeviceFeatures, textureCompressionASTC_LDR)
    check offsetOf(VkPhysicalDeviceFeatures, textureCompressionBC) == offsetOf(CVkPhysicalDeviceFeatures, textureCompressionBC)
    check offsetOf(VkPhysicalDeviceFeatures, occlusionQueryPrecise) == offsetOf(CVkPhysicalDeviceFeatures, occlusionQueryPrecise)
    check offsetOf(VkPhysicalDeviceFeatures, pipelineStatisticsQuery) == offsetOf(CVkPhysicalDeviceFeatures, pipelineStatisticsQuery)
    check offsetOf(VkPhysicalDeviceFeatures, vertexPipelineStoresAndAtomics) == offsetOf(CVkPhysicalDeviceFeatures, vertexPipelineStoresAndAtomics)
    check offsetOf(VkPhysicalDeviceFeatures, fragmentStoresAndAtomics) == offsetOf(CVkPhysicalDeviceFeatures, fragmentStoresAndAtomics)
    check offsetOf(VkPhysicalDeviceFeatures, shaderTessellationAndGeometryPointSize) == offsetOf(CVkPhysicalDeviceFeatures, shaderTessellationAndGeometryPointSize)
    check offsetOf(VkPhysicalDeviceFeatures, shaderImageGatherExtended) == offsetOf(CVkPhysicalDeviceFeatures, shaderImageGatherExtended)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageImageExtendedFormats) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageImageExtendedFormats)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageImageMultisample) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageImageMultisample)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageImageReadWithoutFormat) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageImageReadWithoutFormat)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageImageWriteWithoutFormat) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageImageWriteWithoutFormat)
    check offsetOf(VkPhysicalDeviceFeatures, shaderUniformBufferArrayDynamicIndexing) == offsetOf(CVkPhysicalDeviceFeatures, shaderUniformBufferArrayDynamicIndexing)
    check offsetOf(VkPhysicalDeviceFeatures, shaderSampledImageArrayDynamicIndexing) == offsetOf(CVkPhysicalDeviceFeatures, shaderSampledImageArrayDynamicIndexing)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageBufferArrayDynamicIndexing) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageBufferArrayDynamicIndexing)
    check offsetOf(VkPhysicalDeviceFeatures, shaderStorageImageArrayDynamicIndexing) == offsetOf(CVkPhysicalDeviceFeatures, shaderStorageImageArrayDynamicIndexing)
    check offsetOf(VkPhysicalDeviceFeatures, shaderClipDistance) == offsetOf(CVkPhysicalDeviceFeatures, shaderClipDistance)
    check offsetOf(VkPhysicalDeviceFeatures, shaderCullDistance) == offsetOf(CVkPhysicalDeviceFeatures, shaderCullDistance)
    check offsetOf(VkPhysicalDeviceFeatures, shaderFloat64) == offsetOf(CVkPhysicalDeviceFeatures, shaderFloat64)
    check offsetOf(VkPhysicalDeviceFeatures, shaderInt64) == offsetOf(CVkPhysicalDeviceFeatures, shaderInt64)
    check offsetOf(VkPhysicalDeviceFeatures, shaderInt16) == offsetOf(CVkPhysicalDeviceFeatures, shaderInt16)
    check offsetOf(VkPhysicalDeviceFeatures, shaderResourceResidency) == offsetOf(CVkPhysicalDeviceFeatures, shaderResourceResidency)
    check offsetOf(VkPhysicalDeviceFeatures, shaderResourceMinLod) == offsetOf(CVkPhysicalDeviceFeatures, shaderResourceMinLod)
    check offsetOf(VkPhysicalDeviceFeatures, sparseBinding) == offsetOf(CVkPhysicalDeviceFeatures, sparseBinding)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidencyBuffer) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidencyBuffer)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidencyImage2D) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidencyImage2D)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidencyImage3D) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidencyImage3D)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidency2Samples) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidency2Samples)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidency4Samples) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidency4Samples)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidency8Samples) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidency8Samples)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidency16Samples) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidency16Samples)
    check offsetOf(VkPhysicalDeviceFeatures, sparseResidencyAliased) == offsetOf(CVkPhysicalDeviceFeatures, sparseResidencyAliased)
    check offsetOf(VkPhysicalDeviceFeatures, variableMultisampleRate) == offsetOf(CVkPhysicalDeviceFeatures, variableMultisampleRate)
    check offsetOf(VkPhysicalDeviceFeatures, inheritedQueries) == offsetOf(CVkPhysicalDeviceFeatures, inheritedQueries)
    checkpoint "VkPhysicalDeviceFeatures2"
    check sizeof(VkPhysicalDeviceFeatures2) == sizeof(CVkPhysicalDeviceFeatures2)
    check offsetOf(VkPhysicalDeviceFeatures2, sType) == offsetOf(CVkPhysicalDeviceFeatures2, sType)
    check offsetOf(VkPhysicalDeviceFeatures2, pNext) == offsetOf(CVkPhysicalDeviceFeatures2, pNext)
    check offsetOf(VkPhysicalDeviceFeatures2, features) == offsetOf(CVkPhysicalDeviceFeatures2, features)
    checkpoint "VkPhysicalDeviceBufferDeviceAddressFeatures"
    check sizeof(VkPhysicalDeviceBufferDeviceAddressFeatures) == sizeof(CVkPhysicalDeviceBufferDeviceAddressFeatures)
    check offsetOf(VkPhysicalDeviceBufferDeviceAddressFeatures, sType) == offsetOf(CVkPhysicalDeviceBufferDeviceAddressFeatures, sType)
    check offsetOf(VkPhysicalDeviceBufferDeviceAddressFeatures, pNext) == offsetOf(CVkPhysicalDeviceBufferDeviceAddressFeatures, pNext)
    check offsetOf(VkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddress) == offsetOf(CVkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddress)
    check offsetOf(VkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddressCaptureReplay) == offsetOf(CVkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddressCaptureReplay)
    check offsetOf(VkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddressMultiDevice) == offsetOf(CVkPhysicalDeviceBufferDeviceAddressFeatures, bufferDeviceAddressMultiDevice)
    checkpoint "VkPhysicalDeviceScalarBlockLayoutFeatures"
    check sizeof(VkPhysicalDeviceScalarBlockLayoutFeatures) == sizeof(CVkPhysicalDeviceScalarBlockLayoutFeatures)
    check offsetOf(VkPhysicalDeviceScalarBlockLayoutFeatures, sType) == offsetOf(CVkPhysicalDeviceScalarBlockLayoutFeatures, sType)
    check offsetOf(VkPhysicalDeviceScalarBlockLayoutFeatures, pNext) == offsetOf(CVkPhysicalDeviceScalarBlockLayoutFeatures, pNext)
    check offsetOf(VkPhysicalDeviceScalarBlockLayoutFeatures, scalarBlockLayout) == offsetOf(CVkPhysicalDeviceScalarBlockLayoutFeatures, scalarBlockLayout)
    checkpoint "VkPhysicalDevice8BitStorageFeatures"
    check sizeof(VkPhysicalDevice8BitStorageFeatures) == sizeof(CVkPhysicalDevice8BitStorageFeatures)
    check offsetOf(VkPhysicalDevice8BitStorageFeatures, sType) == offsetOf(CVkPhysicalDevice8BitStorageFeatures, sType)
    check offsetOf(VkPhysicalDevice8BitStorageFeatures, pNext) == offsetOf(CVkPhysicalDevice8BitStorageFeatures, pNext)
    check offsetOf(VkPhysicalDevice8BitStorageFeatures, storageBuffer8BitAccess) == offsetOf(CVkPhysicalDevice8BitStorageFeatures, storageBuffer8BitAccess)
    check offsetOf(VkPhysicalDevice8BitStorageFeatures, uniformAndStorageBuffer8BitAccess) == offsetOf(CVkPhysicalDevice8BitStorageFeatures, uniformAndStorageBuffer8BitAccess)
    check offsetOf(VkPhysicalDevice8BitStorageFeatures, storagePushConstant8) == offsetOf(CVkPhysicalDevice8BitStorageFeatures, storagePushConstant8)
    checkpoint "VkPhysicalDevice16BitStorageFeatures"
    check sizeof(VkPhysicalDevice16BitStorageFeatures) == sizeof(CVkPhysicalDevice16BitStorageFeatures)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, sType) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, sType)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, pNext) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, pNext)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, storageBuffer16BitAccess) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, storageBuffer16BitAccess)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, uniformAndStorageBuffer16BitAccess) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, uniformAndStorageBuffer16BitAccess)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, storagePushConstant16) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, storagePushConstant16)
    check offsetOf(VkPhysicalDevice16BitStorageFeatures, storageInputOutput16) == offsetOf(CVkPhysicalDevice16BitStorageFeatures, storageInputOutput16)
    checkpoint "VkPhysicalDeviceShaderFloat16Int8Features"
    check sizeof(VkPhysicalDeviceShaderFloat16Int8Features) == sizeof(CVkPhysicalDeviceShaderFloat16Int8Features)
    check offsetOf(VkPhysicalDeviceShaderFloat16Int8Features, sType) == offsetOf(CVkPhysicalDeviceShaderFloat16Int8Features, sType)
    check offsetOf(VkPhysicalDeviceShaderFloat16Int8Features, pNext) == offsetOf(CVkPhysicalDeviceShaderFloat16Int8Features, pNext)
    check offsetOf(VkPhysicalDeviceShaderFloat16Int8Features, shaderFloat16) == offsetOf(CVkPhysicalDeviceShaderFloat16Int8Features, shaderFloat16)
    check offsetOf(VkPhysicalDeviceShaderFloat16Int8Features, shaderInt8) == offsetOf(CVkPhysicalDeviceShaderFloat16Int8Features, shaderInt8)
    checkpoint "VkMemoryAllocateFlagsInfo"
    check sizeof(VkMemoryAllocateFlagsInfo) == sizeof(CVkMemoryAllocateFlagsInfo)
    check offsetOf(VkMemoryAllocateFlagsInfo, sType) == offsetOf(CVkMemoryAllocateFlagsInfo, sType)
    check offsetOf(VkMemoryAllocateFlagsInfo, pNext) == offsetOf(CVkMemoryAllocateFlagsInfo, pNext)
    check offsetOf(VkMemoryAllocateFlagsInfo, flags) == offsetOf(CVkMemoryAllocateFlagsInfo, flags)
    check offsetOf(VkMemoryAllocateFlagsInfo, deviceMask) == offsetOf(CVkMemoryAllocateFlagsInfo, deviceMask)
    checkpoint "VkBufferDeviceAddressInfo"
    check sizeof(VkBufferDeviceAddressInfo) == sizeof(CVkBufferDeviceAddressInfo)
    check offsetOf(VkBufferDeviceAddressInfo, sType) == offsetOf(CVkBufferDeviceAddressInfo, sType)
    check offsetOf(VkBufferDeviceAddressInfo, pNext) == offsetOf(CVkBufferDeviceAddressInfo, pNext)
    check offsetOf(VkBufferDeviceAddressInfo, buffer) == offsetOf(CVkBufferDeviceAddressInfo, buffer)
    checkpoint "VkExtensionProperties"
    check sizeof(VkExtensionProperties) == sizeof(CVkExtensionProperties)
    check offsetOf(VkExtensionProperties, extensionName) == offsetOf(CVkExtensionProperties, extensionName)
    check offsetOf(VkExtensionProperties, specVersion) == offsetOf(CVkExtensionProperties, specVersion)
    checkpoint "VkPhysicalDeviceLimits"
    check sizeof(VkPhysicalDeviceLimits) == sizeof(CVkPhysicalDeviceLimits)
    check offsetOf(VkPhysicalDeviceLimits, maxImageDimension1D) == offsetOf(CVkPhysicalDeviceLimits, maxImageDimension1D)
    check offsetOf(VkPhysicalDeviceLimits, maxImageDimension2D) == offsetOf(CVkPhysicalDeviceLimits, maxImageDimension2D)
    check offsetOf(VkPhysicalDeviceLimits, maxImageDimension3D) == offsetOf(CVkPhysicalDeviceLimits, maxImageDimension3D)
    check offsetOf(VkPhysicalDeviceLimits, maxImageDimensionCube) == offsetOf(CVkPhysicalDeviceLimits, maxImageDimensionCube)
    check offsetOf(VkPhysicalDeviceLimits, maxImageArrayLayers) == offsetOf(CVkPhysicalDeviceLimits, maxImageArrayLayers)
    check offsetOf(VkPhysicalDeviceLimits, maxTexelBufferElements) == offsetOf(CVkPhysicalDeviceLimits, maxTexelBufferElements)
    check offsetOf(VkPhysicalDeviceLimits, maxUniformBufferRange) == offsetOf(CVkPhysicalDeviceLimits, maxUniformBufferRange)
    check offsetOf(VkPhysicalDeviceLimits, maxStorageBufferRange) == offsetOf(CVkPhysicalDeviceLimits, maxStorageBufferRange)
    check offsetOf(VkPhysicalDeviceLimits, maxPushConstantsSize) == offsetOf(CVkPhysicalDeviceLimits, maxPushConstantsSize)
    check offsetOf(VkPhysicalDeviceLimits, maxMemoryAllocationCount) == offsetOf(CVkPhysicalDeviceLimits, maxMemoryAllocationCount)
    check offsetOf(VkPhysicalDeviceLimits, maxSamplerAllocationCount) == offsetOf(CVkPhysicalDeviceLimits, maxSamplerAllocationCount)
    check offsetOf(VkPhysicalDeviceLimits, bufferImageGranularity) == offsetOf(CVkPhysicalDeviceLimits, bufferImageGranularity)
    check offsetOf(VkPhysicalDeviceLimits, sparseAddressSpaceSize) == offsetOf(CVkPhysicalDeviceLimits, sparseAddressSpaceSize)
    check offsetOf(VkPhysicalDeviceLimits, maxBoundDescriptorSets) == offsetOf(CVkPhysicalDeviceLimits, maxBoundDescriptorSets)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorSamplers) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorSamplers)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorUniformBuffers) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorUniformBuffers)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorStorageBuffers) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorStorageBuffers)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorSampledImages) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorSampledImages)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorStorageImages) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorStorageImages)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageDescriptorInputAttachments) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageDescriptorInputAttachments)
    check offsetOf(VkPhysicalDeviceLimits, maxPerStageResources) == offsetOf(CVkPhysicalDeviceLimits, maxPerStageResources)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetSamplers) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetSamplers)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetUniformBuffers) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetUniformBuffers)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetUniformBuffersDynamic) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetUniformBuffersDynamic)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetStorageBuffers) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetStorageBuffers)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetStorageBuffersDynamic) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetStorageBuffersDynamic)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetSampledImages) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetSampledImages)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetStorageImages) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetStorageImages)
    check offsetOf(VkPhysicalDeviceLimits, maxDescriptorSetInputAttachments) == offsetOf(CVkPhysicalDeviceLimits, maxDescriptorSetInputAttachments)
    check offsetOf(VkPhysicalDeviceLimits, maxVertexInputAttributes) == offsetOf(CVkPhysicalDeviceLimits, maxVertexInputAttributes)
    check offsetOf(VkPhysicalDeviceLimits, maxVertexInputBindings) == offsetOf(CVkPhysicalDeviceLimits, maxVertexInputBindings)
    check offsetOf(VkPhysicalDeviceLimits, maxVertexInputAttributeOffset) == offsetOf(CVkPhysicalDeviceLimits, maxVertexInputAttributeOffset)
    check offsetOf(VkPhysicalDeviceLimits, maxVertexInputBindingStride) == offsetOf(CVkPhysicalDeviceLimits, maxVertexInputBindingStride)
    check offsetOf(VkPhysicalDeviceLimits, maxVertexOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxVertexOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationGenerationLevel) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationGenerationLevel)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationPatchSize) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationPatchSize)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationControlPerVertexInputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationControlPerVertexInputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationControlPerVertexOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationControlPerVertexOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationControlPerPatchOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationControlPerPatchOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationControlTotalOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationControlTotalOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationEvaluationInputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationEvaluationInputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxTessellationEvaluationOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxTessellationEvaluationOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxGeometryShaderInvocations) == offsetOf(CVkPhysicalDeviceLimits, maxGeometryShaderInvocations)
    check offsetOf(VkPhysicalDeviceLimits, maxGeometryInputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxGeometryInputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxGeometryOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxGeometryOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxGeometryOutputVertices) == offsetOf(CVkPhysicalDeviceLimits, maxGeometryOutputVertices)
    check offsetOf(VkPhysicalDeviceLimits, maxGeometryTotalOutputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxGeometryTotalOutputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxFragmentInputComponents) == offsetOf(CVkPhysicalDeviceLimits, maxFragmentInputComponents)
    check offsetOf(VkPhysicalDeviceLimits, maxFragmentOutputAttachments) == offsetOf(CVkPhysicalDeviceLimits, maxFragmentOutputAttachments)
    check offsetOf(VkPhysicalDeviceLimits, maxFragmentDualSrcAttachments) == offsetOf(CVkPhysicalDeviceLimits, maxFragmentDualSrcAttachments)
    check offsetOf(VkPhysicalDeviceLimits, maxFragmentCombinedOutputResources) == offsetOf(CVkPhysicalDeviceLimits, maxFragmentCombinedOutputResources)
    check offsetOf(VkPhysicalDeviceLimits, maxComputeSharedMemorySize) == offsetOf(CVkPhysicalDeviceLimits, maxComputeSharedMemorySize)
    check offsetOf(VkPhysicalDeviceLimits, maxComputeWorkGroupCount) == offsetOf(CVkPhysicalDeviceLimits, maxComputeWorkGroupCount)
    check offsetOf(VkPhysicalDeviceLimits, maxComputeWorkGroupInvocations) == offsetOf(CVkPhysicalDeviceLimits, maxComputeWorkGroupInvocations)
    check offsetOf(VkPhysicalDeviceLimits, maxComputeWorkGroupSize) == offsetOf(CVkPhysicalDeviceLimits, maxComputeWorkGroupSize)
    check offsetOf(VkPhysicalDeviceLimits, subPixelPrecisionBits) == offsetOf(CVkPhysicalDeviceLimits, subPixelPrecisionBits)
    check offsetOf(VkPhysicalDeviceLimits, subTexelPrecisionBits) == offsetOf(CVkPhysicalDeviceLimits, subTexelPrecisionBits)
    check offsetOf(VkPhysicalDeviceLimits, mipmapPrecisionBits) == offsetOf(CVkPhysicalDeviceLimits, mipmapPrecisionBits)
    check offsetOf(VkPhysicalDeviceLimits, maxDrawIndexedIndexValue) == offsetOf(CVkPhysicalDeviceLimits, maxDrawIndexedIndexValue)
    check offsetOf(VkPhysicalDeviceLimits, maxDrawIndirectCount) == offsetOf(CVkPhysicalDeviceLimits, maxDrawIndirectCount)
    check offsetOf(VkPhysicalDeviceLimits, maxSamplerLodBias) == offsetOf(CVkPhysicalDeviceLimits, maxSamplerLodBias)
    check offsetOf(VkPhysicalDeviceLimits, maxSamplerAnisotropy) == offsetOf(CVkPhysicalDeviceLimits, maxSamplerAnisotropy)
    check offsetOf(VkPhysicalDeviceLimits, maxViewports) == offsetOf(CVkPhysicalDeviceLimits, maxViewports)
    check offsetOf(VkPhysicalDeviceLimits, maxViewportDimensions) == offsetOf(CVkPhysicalDeviceLimits, maxViewportDimensions)
    check offsetOf(VkPhysicalDeviceLimits, viewportBoundsRange) == offsetOf(CVkPhysicalDeviceLimits, viewportBoundsRange)
    check offsetOf(VkPhysicalDeviceLimits, viewportSubPixelBits) == offsetOf(CVkPhysicalDeviceLimits, viewportSubPixelBits)
    check offsetOf(VkPhysicalDeviceLimits, minMemoryMapAlignment) == offsetOf(CVkPhysicalDeviceLimits, minMemoryMapAlignment)
    check offsetOf(VkPhysicalDeviceLimits, minTexelBufferOffsetAlignment) == offsetOf(CVkPhysicalDeviceLimits, minTexelBufferOffsetAlignment)
    check offsetOf(VkPhysicalDeviceLimits, minUniformBufferOffsetAlignment) == offsetOf(CVkPhysicalDeviceLimits, minUniformBufferOffsetAlignment)
    check offsetOf(VkPhysicalDeviceLimits, minStorageBufferOffsetAlignment) == offsetOf(CVkPhysicalDeviceLimits, minStorageBufferOffsetAlignment)
    check offsetOf(VkPhysicalDeviceLimits, minTexelOffset) == offsetOf(CVkPhysicalDeviceLimits, minTexelOffset)
    check offsetOf(VkPhysicalDeviceLimits, maxTexelOffset) == offsetOf(CVkPhysicalDeviceLimits, maxTexelOffset)
    check offsetOf(VkPhysicalDeviceLimits, minTexelGatherOffset) == offsetOf(CVkPhysicalDeviceLimits, minTexelGatherOffset)
    check offsetOf(VkPhysicalDeviceLimits, maxTexelGatherOffset) == offsetOf(CVkPhysicalDeviceLimits, maxTexelGatherOffset)
    check offsetOf(VkPhysicalDeviceLimits, minInterpolationOffset) == offsetOf(CVkPhysicalDeviceLimits, minInterpolationOffset)
    check offsetOf(VkPhysicalDeviceLimits, maxInterpolationOffset) == offsetOf(CVkPhysicalDeviceLimits, maxInterpolationOffset)
    check offsetOf(VkPhysicalDeviceLimits, subPixelInterpolationOffsetBits) == offsetOf(CVkPhysicalDeviceLimits, subPixelInterpolationOffsetBits)
    check offsetOf(VkPhysicalDeviceLimits, maxFramebufferWidth) == offsetOf(CVkPhysicalDeviceLimits, maxFramebufferWidth)
    check offsetOf(VkPhysicalDeviceLimits, maxFramebufferHeight) == offsetOf(CVkPhysicalDeviceLimits, maxFramebufferHeight)
    check offsetOf(VkPhysicalDeviceLimits, maxFramebufferLayers) == offsetOf(CVkPhysicalDeviceLimits, maxFramebufferLayers)
    check offsetOf(VkPhysicalDeviceLimits, framebufferColorSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, framebufferColorSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, framebufferDepthSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, framebufferDepthSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, framebufferStencilSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, framebufferStencilSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, framebufferNoAttachmentsSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, framebufferNoAttachmentsSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, maxColorAttachments) == offsetOf(CVkPhysicalDeviceLimits, maxColorAttachments)
    check offsetOf(VkPhysicalDeviceLimits, sampledImageColorSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, sampledImageColorSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, sampledImageIntegerSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, sampledImageIntegerSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, sampledImageDepthSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, sampledImageDepthSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, sampledImageStencilSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, sampledImageStencilSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, storageImageSampleCounts) == offsetOf(CVkPhysicalDeviceLimits, storageImageSampleCounts)
    check offsetOf(VkPhysicalDeviceLimits, maxSampleMaskWords) == offsetOf(CVkPhysicalDeviceLimits, maxSampleMaskWords)
    check offsetOf(VkPhysicalDeviceLimits, timestampComputeAndGraphics) == offsetOf(CVkPhysicalDeviceLimits, timestampComputeAndGraphics)
    check offsetOf(VkPhysicalDeviceLimits, timestampPeriod) == offsetOf(CVkPhysicalDeviceLimits, timestampPeriod)
    check offsetOf(VkPhysicalDeviceLimits, maxClipDistances) == offsetOf(CVkPhysicalDeviceLimits, maxClipDistances)
    check offsetOf(VkPhysicalDeviceLimits, maxCullDistances) == offsetOf(CVkPhysicalDeviceLimits, maxCullDistances)
    check offsetOf(VkPhysicalDeviceLimits, maxCombinedClipAndCullDistances) == offsetOf(CVkPhysicalDeviceLimits, maxCombinedClipAndCullDistances)
    check offsetOf(VkPhysicalDeviceLimits, discreteQueuePriorities) == offsetOf(CVkPhysicalDeviceLimits, discreteQueuePriorities)
    check offsetOf(VkPhysicalDeviceLimits, pointSizeRange) == offsetOf(CVkPhysicalDeviceLimits, pointSizeRange)
    check offsetOf(VkPhysicalDeviceLimits, lineWidthRange) == offsetOf(CVkPhysicalDeviceLimits, lineWidthRange)
    check offsetOf(VkPhysicalDeviceLimits, pointSizeGranularity) == offsetOf(CVkPhysicalDeviceLimits, pointSizeGranularity)
    check offsetOf(VkPhysicalDeviceLimits, lineWidthGranularity) == offsetOf(CVkPhysicalDeviceLimits, lineWidthGranularity)
    check offsetOf(VkPhysicalDeviceLimits, strictLines) == offsetOf(CVkPhysicalDeviceLimits, strictLines)
    check offsetOf(VkPhysicalDeviceLimits, standardSampleLocations) == offsetOf(CVkPhysicalDeviceLimits, standardSampleLocations)
    check offsetOf(VkPhysicalDeviceLimits, optimalBufferCopyOffsetAlignment) == offsetOf(CVkPhysicalDeviceLimits, optimalBufferCopyOffsetAlignment)
    check offsetOf(VkPhysicalDeviceLimits, optimalBufferCopyRowPitchAlignment) == offsetOf(CVkPhysicalDeviceLimits, optimalBufferCopyRowPitchAlignment)
    check offsetOf(VkPhysicalDeviceLimits, nonCoherentAtomSize) == offsetOf(CVkPhysicalDeviceLimits, nonCoherentAtomSize)
    checkpoint "VkPhysicalDeviceSparseProperties"
    check sizeof(VkPhysicalDeviceSparseProperties) == sizeof(CVkPhysicalDeviceSparseProperties)
    check offsetOf(VkPhysicalDeviceSparseProperties, residencyStandard2DBlockShape) == offsetOf(CVkPhysicalDeviceSparseProperties, residencyStandard2DBlockShape)
    check offsetOf(VkPhysicalDeviceSparseProperties, residencyStandard2DMultisampleBlockShape) == offsetOf(CVkPhysicalDeviceSparseProperties, residencyStandard2DMultisampleBlockShape)
    check offsetOf(VkPhysicalDeviceSparseProperties, residencyStandard3DBlockShape) == offsetOf(CVkPhysicalDeviceSparseProperties, residencyStandard3DBlockShape)
    check offsetOf(VkPhysicalDeviceSparseProperties, residencyAlignedMipSize) == offsetOf(CVkPhysicalDeviceSparseProperties, residencyAlignedMipSize)
    check offsetOf(VkPhysicalDeviceSparseProperties, residencyNonResidentStrict) == offsetOf(CVkPhysicalDeviceSparseProperties, residencyNonResidentStrict)
    checkpoint "VkPhysicalDeviceProperties"
    check sizeof(VkPhysicalDeviceProperties) == sizeof(CVkPhysicalDeviceProperties)
    check offsetOf(VkPhysicalDeviceProperties, apiVersion) == offsetOf(CVkPhysicalDeviceProperties, apiVersion)
    check offsetOf(VkPhysicalDeviceProperties, driverVersion) == offsetOf(CVkPhysicalDeviceProperties, driverVersion)
    check offsetOf(VkPhysicalDeviceProperties, vendorID) == offsetOf(CVkPhysicalDeviceProperties, vendorID)
    check offsetOf(VkPhysicalDeviceProperties, deviceID) == offsetOf(CVkPhysicalDeviceProperties, deviceID)
    check offsetOf(VkPhysicalDeviceProperties, deviceType) == offsetOf(CVkPhysicalDeviceProperties, deviceType)
    check offsetOf(VkPhysicalDeviceProperties, deviceName) == offsetOf(CVkPhysicalDeviceProperties, deviceName)
    check offsetOf(VkPhysicalDeviceProperties, pipelineCacheUUID) == offsetOf(CVkPhysicalDeviceProperties, pipelineCacheUUID)
    check offsetOf(VkPhysicalDeviceProperties, limits) == offsetOf(CVkPhysicalDeviceProperties, limits)
    check offsetOf(VkPhysicalDeviceProperties, sparseProperties) == offsetOf(CVkPhysicalDeviceProperties, sparseProperties)
    checkpoint "VkExtent3D"
    check sizeof(VkExtent3D) == sizeof(CVkExtent3D)
    check offsetOf(VkExtent3D, width) == offsetOf(CVkExtent3D, width)
    check offsetOf(VkExtent3D, height) == offsetOf(CVkExtent3D, height)
    check offsetOf(VkExtent3D, depth) == offsetOf(CVkExtent3D, depth)
    checkpoint "VkQueueFamilyProperties"
    check sizeof(VkQueueFamilyProperties) == sizeof(CVkQueueFamilyProperties)
    check offsetOf(VkQueueFamilyProperties, queueFlags) == offsetOf(CVkQueueFamilyProperties, queueFlags)
    check offsetOf(VkQueueFamilyProperties, queueCount) == offsetOf(CVkQueueFamilyProperties, queueCount)
    check offsetOf(VkQueueFamilyProperties, timestampValidBits) == offsetOf(CVkQueueFamilyProperties, timestampValidBits)
    check offsetOf(VkQueueFamilyProperties, minImageTransferGranularity) == offsetOf(CVkQueueFamilyProperties, minImageTransferGranularity)
    checkpoint "VkMemoryRequirements"
    check sizeof(VkMemoryRequirements) == sizeof(CVkMemoryRequirements)
    check offsetOf(VkMemoryRequirements, size) == offsetOf(CVkMemoryRequirements, size)
    check offsetOf(VkMemoryRequirements, alignment) == offsetOf(CVkMemoryRequirements, alignment)
    check offsetOf(VkMemoryRequirements, memoryTypeBits) == offsetOf(CVkMemoryRequirements, memoryTypeBits)
    checkpoint "VkMemoryType"
    check sizeof(VkMemoryType) == sizeof(CVkMemoryType)
    check offsetOf(VkMemoryType, propertyFlags) == offsetOf(CVkMemoryType, propertyFlags)
    check offsetOf(VkMemoryType, heapIndex) == offsetOf(CVkMemoryType, heapIndex)
    checkpoint "VkMemoryHeap"
    check sizeof(VkMemoryHeap) == sizeof(CVkMemoryHeap)
    check offsetOf(VkMemoryHeap, size) == offsetOf(CVkMemoryHeap, size)
    check offsetOf(VkMemoryHeap, flags) == offsetOf(CVkMemoryHeap, flags)
    checkpoint "VkPhysicalDeviceMemoryProperties"
    check sizeof(VkPhysicalDeviceMemoryProperties) == sizeof(CVkPhysicalDeviceMemoryProperties)
    check offsetOf(VkPhysicalDeviceMemoryProperties, memoryTypeCount) == offsetOf(CVkPhysicalDeviceMemoryProperties, memoryTypeCount)
    check offsetOf(VkPhysicalDeviceMemoryProperties, memoryTypes) == offsetOf(CVkPhysicalDeviceMemoryProperties, memoryTypes)
    check offsetOf(VkPhysicalDeviceMemoryProperties, memoryHeapCount) == offsetOf(CVkPhysicalDeviceMemoryProperties, memoryHeapCount)
    check offsetOf(VkPhysicalDeviceMemoryProperties, memoryHeaps) == offsetOf(CVkPhysicalDeviceMemoryProperties, memoryHeaps)
    checkpoint "VkPhysicalDeviceFloatControlsProperties"
    check sizeof(VkPhysicalDeviceFloatControlsProperties) == sizeof(CVkPhysicalDeviceFloatControlsProperties)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, sType) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, sType)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, pNext) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, pNext)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, denormBehaviorIndependence) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, denormBehaviorIndependence)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, roundingModeIndependence) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, roundingModeIndependence)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat16) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat16)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat32) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat32)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat64) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderSignedZeroInfNanPreserveFloat64)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat16) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat16)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat32) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat32)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat64) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormPreserveFloat64)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat16) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat16)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat32) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat32)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat64) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderDenormFlushToZeroFloat64)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat16) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat16)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat32) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat32)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat64) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTEFloat64)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat16) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat16)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat32) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat32)
    check offsetOf(VkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat64) == offsetOf(CVkPhysicalDeviceFloatControlsProperties, shaderRoundingModeRTZFloat64)
    checkpoint "VkPhysicalDeviceProperties2"
    check sizeof(VkPhysicalDeviceProperties2) == sizeof(CVkPhysicalDeviceProperties2)
    check offsetOf(VkPhysicalDeviceProperties2, sType) == offsetOf(CVkPhysicalDeviceProperties2, sType)
    check offsetOf(VkPhysicalDeviceProperties2, pNext) == offsetOf(CVkPhysicalDeviceProperties2, pNext)
    check offsetOf(VkPhysicalDeviceProperties2, properties) == offsetOf(CVkPhysicalDeviceProperties2, properties)
