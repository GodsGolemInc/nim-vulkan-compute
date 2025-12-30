## Vulkan Compute API FFI Types
##
## Low-level type definitions for Vulkan API bindings.

type
  # Opaque handle types (non-dispatchable)
  VkInstance* = distinct pointer
  VkPhysicalDevice* = distinct pointer
  VkDevice* = distinct pointer
  VkQueue* = distinct pointer
  VkCommandPool* = distinct uint64
  VkCommandBuffer* = distinct pointer
  VkBuffer* = distinct uint64
  VkDeviceMemory* = distinct uint64
  VkShaderModule* = distinct uint64
  VkPipelineLayout* = distinct uint64
  VkPipeline* = distinct uint64
  VkDescriptorSetLayout* = distinct uint64
  VkDescriptorPool* = distinct uint64
  VkDescriptorSet* = distinct uint64
  VkFence* = distinct uint64
  VkSemaphore* = distinct uint64
  VkQueryPool* = distinct uint64
  VkPipelineCache* = distinct uint64

  VkDeviceSize* = uint64
  VkBool32* = uint32
  VkFlags* = uint32

  ## Vulkan result codes
  VkResult* {.size: sizeof(cint).} = enum
    VK_ERROR_UNKNOWN = -13
    VK_ERROR_FRAGMENTED_POOL = -12
    VK_ERROR_FORMAT_NOT_SUPPORTED = -11
    VK_ERROR_TOO_MANY_OBJECTS = -10
    VK_ERROR_INCOMPATIBLE_DRIVER = -9
    VK_ERROR_FEATURE_NOT_PRESENT = -8
    VK_ERROR_EXTENSION_NOT_PRESENT = -7
    VK_ERROR_LAYER_NOT_PRESENT = -6
    VK_ERROR_MEMORY_MAP_FAILED = -5
    VK_ERROR_DEVICE_LOST = -4
    VK_ERROR_INITIALIZATION_FAILED = -3
    VK_ERROR_OUT_OF_DEVICE_MEMORY = -2
    VK_ERROR_OUT_OF_HOST_MEMORY = -1
    VK_SUCCESS = 0
    VK_NOT_READY = 1
    VK_TIMEOUT = 2
    VK_EVENT_SET = 3
    VK_EVENT_RESET = 4
    VK_INCOMPLETE = 5
    VK_SUBOPTIMAL_KHR = 1000001003
    VK_ERROR_OUT_OF_DATE_KHR = -1000001004
    VK_ERROR_VALIDATION_FAILED_EXT = -1000011001

  ## Physical device types
  VkPhysicalDeviceType* {.size: sizeof(cint).} = enum
    VK_PHYSICAL_DEVICE_TYPE_OTHER = 0
    VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU = 1
    VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU = 2
    VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU = 3
    VK_PHYSICAL_DEVICE_TYPE_CPU = 4

  ## Queue flags
  VkQueueFlagBits* {.size: sizeof(cuint).} = enum
    VK_QUEUE_GRAPHICS_BIT = 0x00000001
    VK_QUEUE_COMPUTE_BIT = 0x00000002
    VK_QUEUE_TRANSFER_BIT = 0x00000004
    VK_QUEUE_SPARSE_BINDING_BIT = 0x00000008
    VK_QUEUE_PROTECTED_BIT = 0x00000010

  VkQueueFlags* = VkFlags

  ## Memory property flags
  VkMemoryPropertyFlagBits* {.size: sizeof(cuint).} = enum
    VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT = 0x00000001
    VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT = 0x00000002
    VK_MEMORY_PROPERTY_HOST_COHERENT_BIT = 0x00000004
    VK_MEMORY_PROPERTY_HOST_CACHED_BIT = 0x00000008
    VK_MEMORY_PROPERTY_LAZILY_ALLOCATED_BIT = 0x00000010

  VkMemoryPropertyFlags* = VkFlags

  ## Buffer usage flags
  VkBufferUsageFlagBits* {.size: sizeof(cuint).} = enum
    VK_BUFFER_USAGE_TRANSFER_SRC_BIT = 0x00000001
    VK_BUFFER_USAGE_TRANSFER_DST_BIT = 0x00000002
    VK_BUFFER_USAGE_UNIFORM_TEXEL_BUFFER_BIT = 0x00000004
    VK_BUFFER_USAGE_STORAGE_TEXEL_BUFFER_BIT = 0x00000008
    VK_BUFFER_USAGE_UNIFORM_BUFFER_BIT = 0x00000010
    VK_BUFFER_USAGE_STORAGE_BUFFER_BIT = 0x00000020
    VK_BUFFER_USAGE_INDEX_BUFFER_BIT = 0x00000040
    VK_BUFFER_USAGE_VERTEX_BUFFER_BIT = 0x00000080
    VK_BUFFER_USAGE_INDIRECT_BUFFER_BIT = 0x00000100

  VkBufferUsageFlags* = VkFlags

  ## Descriptor types
  VkDescriptorType* {.size: sizeof(cint).} = enum
    VK_DESCRIPTOR_TYPE_SAMPLER = 0
    VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER = 1
    VK_DESCRIPTOR_TYPE_SAMPLED_IMAGE = 2
    VK_DESCRIPTOR_TYPE_STORAGE_IMAGE = 3
    VK_DESCRIPTOR_TYPE_UNIFORM_TEXEL_BUFFER = 4
    VK_DESCRIPTOR_TYPE_STORAGE_TEXEL_BUFFER = 5
    VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER = 6
    VK_DESCRIPTOR_TYPE_STORAGE_BUFFER = 7
    VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER_DYNAMIC = 8
    VK_DESCRIPTOR_TYPE_STORAGE_BUFFER_DYNAMIC = 9
    VK_DESCRIPTOR_TYPE_INPUT_ATTACHMENT = 10

  ## Shader stage flags
  VkShaderStageFlagBits* {.size: sizeof(cuint).} = enum
    VK_SHADER_STAGE_VERTEX_BIT = 0x00000001
    VK_SHADER_STAGE_TESSELLATION_CONTROL_BIT = 0x00000002
    VK_SHADER_STAGE_TESSELLATION_EVALUATION_BIT = 0x00000004
    VK_SHADER_STAGE_GEOMETRY_BIT = 0x00000008
    VK_SHADER_STAGE_FRAGMENT_BIT = 0x00000010
    VK_SHADER_STAGE_COMPUTE_BIT = 0x00000020
    VK_SHADER_STAGE_ALL_GRAPHICS = 0x0000001F
    VK_SHADER_STAGE_ALL = 0x7FFFFFFF

  VkShaderStageFlags* = VkFlags

  ## Pipeline stage flags
  VkPipelineStageFlagBits* {.size: sizeof(cuint).} = enum
    VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT = 0x00000001
    VK_PIPELINE_STAGE_DRAW_INDIRECT_BIT = 0x00000002
    VK_PIPELINE_STAGE_VERTEX_INPUT_BIT = 0x00000004
    VK_PIPELINE_STAGE_VERTEX_SHADER_BIT = 0x00000008
    VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT = 0x00000800
    VK_PIPELINE_STAGE_TRANSFER_BIT = 0x00001000
    VK_PIPELINE_STAGE_BOTTOM_OF_PIPE_BIT = 0x00002000
    VK_PIPELINE_STAGE_HOST_BIT = 0x00004000
    VK_PIPELINE_STAGE_ALL_GRAPHICS_BIT = 0x00008000
    VK_PIPELINE_STAGE_ALL_COMMANDS_BIT = 0x00010000

  VkPipelineStageFlags* = VkFlags

  ## Access flags
  VkAccessFlagBits* {.size: sizeof(cuint).} = enum
    VK_ACCESS_INDIRECT_COMMAND_READ_BIT = 0x00000001
    VK_ACCESS_INDEX_READ_BIT = 0x00000002
    VK_ACCESS_VERTEX_ATTRIBUTE_READ_BIT = 0x00000004
    VK_ACCESS_UNIFORM_READ_BIT = 0x00000008
    VK_ACCESS_INPUT_ATTACHMENT_READ_BIT = 0x00000010
    VK_ACCESS_SHADER_READ_BIT = 0x00000020
    VK_ACCESS_SHADER_WRITE_BIT = 0x00000040
    VK_ACCESS_TRANSFER_READ_BIT = 0x00000800
    VK_ACCESS_TRANSFER_WRITE_BIT = 0x00001000
    VK_ACCESS_HOST_READ_BIT = 0x00002000
    VK_ACCESS_HOST_WRITE_BIT = 0x00004000
    VK_ACCESS_MEMORY_READ_BIT = 0x00008000
    VK_ACCESS_MEMORY_WRITE_BIT = 0x00010000

  VkAccessFlags* = VkFlags

  ## Pipeline bind point
  VkPipelineBindPoint* {.size: sizeof(cint).} = enum
    VK_PIPELINE_BIND_POINT_GRAPHICS = 0
    VK_PIPELINE_BIND_POINT_COMPUTE = 1

  ## Query type
  VkQueryType* {.size: sizeof(cint).} = enum
    VK_QUERY_TYPE_OCCLUSION = 0
    VK_QUERY_TYPE_PIPELINE_STATISTICS = 1
    VK_QUERY_TYPE_TIMESTAMP = 2

  ## Command buffer level
  VkCommandBufferLevel* {.size: sizeof(cint).} = enum
    VK_COMMAND_BUFFER_LEVEL_PRIMARY = 0
    VK_COMMAND_BUFFER_LEVEL_SECONDARY = 1

  ## Command buffer usage flags
  VkCommandBufferUsageFlagBits* {.size: sizeof(cuint).} = enum
    VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT = 0x00000001
    VK_COMMAND_BUFFER_USAGE_RENDER_PASS_CONTINUE_BIT = 0x00000002
    VK_COMMAND_BUFFER_USAGE_SIMULTANEOUS_USE_BIT = 0x00000004

  VkCommandBufferUsageFlags* = VkFlags

  ## Fence create flags
  VkFenceCreateFlagBits* {.size: sizeof(cuint).} = enum
    VK_FENCE_CREATE_SIGNALED_BIT = 0x00000001

  VkFenceCreateFlags* = VkFlags

# Special values
const
  VK_NULL_HANDLE* = 0'u64
  VK_WHOLE_SIZE* = high(uint64)
  VK_TRUE* = VkBool32(1)
  VK_FALSE* = VkBool32(0)

# Null handles
const
  VK_INSTANCE_NULL* = VkInstance(nil)
  VK_DEVICE_NULL* = VkDevice(nil)
  VK_BUFFER_NULL* = VkBuffer(0)
  VK_PIPELINE_NULL* = VkPipeline(0)
  VK_PIPELINE_LAYOUT_NULL* = VkPipelineLayout(0)
  VK_DESCRIPTOR_SET_LAYOUT_NULL* = VkDescriptorSetLayout(0)
  VK_DESCRIPTOR_POOL_NULL* = VkDescriptorPool(0)
  VK_DESCRIPTOR_SET_NULL* = VkDescriptorSet(0)
  VK_FENCE_NULL* = VkFence(0)
  VK_SEMAPHORE_NULL* = VkSemaphore(0)
  VK_QUEUE_NULL* = VkQueue(nil)
  VK_COMMAND_POOL_NULL* = VkCommandPool(0)
  VK_COMMAND_BUFFER_NULL* = VkCommandBuffer(nil)
  VK_SHADER_MODULE_NULL* = VkShaderModule(0)

# Push constant max size (Vulkan spec minimum guarantee)
const
  VK_MAX_PUSH_CONSTANTS_SIZE* = 128'u32

# Equality operators
proc `==`*(a, b: VkInstance): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: VkDevice): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: VkQueue): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: VkBuffer): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkPipeline): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkPipelineLayout): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkDescriptorSetLayout): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkDescriptorPool): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkDescriptorSet): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkShaderModule): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkFence): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkSemaphore): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkCommandPool): bool = uint64(a) == uint64(b)
proc `==`*(a, b: VkCommandBuffer): bool = cast[pointer](a) == cast[pointer](b)

# String representation
proc `$`*(r: VkResult): string =
  case r
  of VK_SUCCESS: "VK_SUCCESS"
  of VK_NOT_READY: "VK_NOT_READY"
  of VK_TIMEOUT: "VK_TIMEOUT"
  of VK_ERROR_OUT_OF_HOST_MEMORY: "VK_ERROR_OUT_OF_HOST_MEMORY"
  of VK_ERROR_OUT_OF_DEVICE_MEMORY: "VK_ERROR_OUT_OF_DEVICE_MEMORY"
  of VK_ERROR_DEVICE_LOST: "VK_ERROR_DEVICE_LOST"
  of VK_ERROR_INITIALIZATION_FAILED: "VK_ERROR_INITIALIZATION_FAILED"
  else: "VkResult(" & $ord(r) & ")"
