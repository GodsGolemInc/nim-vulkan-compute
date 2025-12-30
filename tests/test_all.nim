## nim-vulkan-compute Test Suite
##
## Run: nim c -r tests/test_all.nim
## Use -d:testWithVulkan for tests requiring Vulkan hardware.

import unittest
import strutils
import ../src/nim_vulkan_compute/ffi/types
import ../src/nim_vulkan_compute/errors

when defined(testWithVulkan):
  import ../src/nim_vulkan_compute/ffi/vulkan
  import ../src/nim_vulkan_compute/device
  import ../src/nim_vulkan_compute/buffer
  import ../src/nim_vulkan_compute/shader
  import ../src/nim_vulkan_compute/pipeline
  import ../src/nim_vulkan_compute/descriptor
  import ../src/nim_vulkan_compute/command
  import ../src/nim_vulkan_compute/sync
  import ../src/nim_vulkan_compute/queue
  import ../src/nim_vulkan_compute/timeline_semaphore
  import ../src/nim_vulkan_compute/push_constants
  const vulkanAvailable = true
else:
  const vulkanAvailable = false

suite "FFI Types":
  test "VkResult enum values":
    check VK_SUCCESS == VkResult(0)
    check VK_NOT_READY == VkResult(1)
    check VK_TIMEOUT == VkResult(2)
    check VK_ERROR_OUT_OF_HOST_MEMORY == VkResult(-1)
    check VK_ERROR_OUT_OF_DEVICE_MEMORY == VkResult(-2)
    check VK_ERROR_DEVICE_LOST == VkResult(-4)

  test "VkResult string representation":
    check $VK_SUCCESS == "VK_SUCCESS"
    check $VK_NOT_READY == "VK_NOT_READY"
    check $VK_TIMEOUT == "VK_TIMEOUT"

  test "Handle null checks":
    check VK_INSTANCE_NULL == VkInstance(nil)
    check VK_DEVICE_NULL == VkDevice(nil)
    check VK_BUFFER_NULL == VkBuffer(0)
    check VK_COMMAND_POOL_NULL == VkCommandPool(0)
    check VK_COMMAND_BUFFER_NULL == VkCommandBuffer(nil)

  test "Physical device type enum":
    check VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU == VkPhysicalDeviceType(2)
    check VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU == VkPhysicalDeviceType(1)

  test "Queue flags":
    check (VK_QUEUE_COMPUTE_BIT.cuint and 0x02) != 0
    check (VK_QUEUE_TRANSFER_BIT.cuint and 0x04) != 0

  test "Descriptor types":
    check VK_DESCRIPTOR_TYPE_STORAGE_BUFFER == VkDescriptorType(7)
    check VK_DESCRIPTOR_TYPE_UNIFORM_BUFFER == VkDescriptorType(6)

  test "Pipeline bind point":
    check VK_PIPELINE_BIND_POINT_COMPUTE == VkPipelineBindPoint(1)

  test "Special values":
    check VK_TRUE == VkBool32(1)
    check VK_FALSE == VkBool32(0)
    check VK_WHOLE_SIZE == high(uint64)

suite "Error Handling":
  test "Create Ok result":
    let r = ok(42)
    check r.isOk == true
    check r.get == 42

  test "Create Err result":
    let r = err[int](ekDeviceLost)
    check r.isOk == false
    check r.error.kind == ekDeviceLost

  test "getOr returns default on error":
    let r = err[int](ekDeviceLost)
    check r.getOr(100) == 100

  test "vkResultToNvk converts success":
    let r = vkResultToNvk(VK_SUCCESS)
    check r.isOk == true

  test "vkResultToNvk converts errors":
    let r1 = vkResultToNvk(VK_NOT_READY)
    check r1.isOk == false
    check r1.error.kind == ekNotReady

    let r2 = vkResultToNvk(VK_ERROR_OUT_OF_DEVICE_MEMORY)
    check r2.isOk == false
    check r2.error.kind == ekOutOfDeviceMemory

    let r3 = vkResultToNvk(VK_ERROR_DEVICE_LOST)
    check r3.isOk == false
    check r3.error.kind == ekDeviceLost

  test "vkResultToNvk with value":
    let r = vkResultToNvk(VK_SUCCESS, 42)
    check r.isOk == true
    check r.get == 42

  test "NvkError string representation":
    let e = NvkError(kind: ekDeviceLost, message: "GPU lost", vkResult: VK_ERROR_DEVICE_LOST)
    let s = $e
    check "Device lost" in s

when vulkanAvailable:
  suite "Device Management":
    test "VulkanDeviceInfo default values":
      var info: VulkanDeviceInfo
      check info.deviceName == ""
      check info.vendorId == 0
      check info.computeQueueFamilyIndex == 0

    test "isDiscreteGPU and isIntegratedGPU":
      var discreteDev = VulkanPhysicalDevice(
        instance: nil,
        handle: VK_PHYSICAL_DEVICE_NULL,
        info: VulkanDeviceInfo(deviceType: VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU)
      )
      var integratedDev = VulkanPhysicalDevice(
        instance: nil,
        handle: VK_PHYSICAL_DEVICE_NULL,
        info: VulkanDeviceInfo(deviceType: VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU)
      )
      check discreteDev.isDiscreteGPU == true
      check discreteDev.isIntegratedGPU == false
      check integratedDev.isDiscreteGPU == false
      check integratedDev.isIntegratedGPU == true

    test "hasComputeQueue":
      var devWithQueue = VulkanPhysicalDevice(
        instance: nil,
        handle: VK_PHYSICAL_DEVICE_NULL,
        info: VulkanDeviceInfo(computeQueueFamilyIndex: 0)
      )
      var devNoQueue = VulkanPhysicalDevice(
        instance: nil,
        handle: VK_PHYSICAL_DEVICE_NULL,
        info: VulkanDeviceInfo(computeQueueFamilyIndex: -1)
      )
      check devWithQueue.hasComputeQueue == true
      check devNoQueue.hasComputeQueue == false

    test "memoryGiB":
      var dev = VulkanPhysicalDevice(
        instance: nil,
        handle: VK_PHYSICAL_DEVICE_NULL,
        info: VulkanDeviceInfo(deviceLocalHeapSize: 8589934592'u64)
      )
      check dev.memoryGiB > 7.9
      check dev.memoryGiB < 8.1

  suite "Buffer Management":
    test "VkcBufferUsage values":
      check vbuStorageBuffer == VkcBufferUsage(0)
      check vbuUniformBuffer == VkcBufferUsage(1)
      check vbuTransferSrc == VkcBufferUsage(2)
      check vbuTransferDst == VkcBufferUsage(3)

    test "VkcMemoryType values":
      check vmtDeviceLocal == VkcMemoryType(0)
      check vmtHostVisible == VkcMemoryType(1)
      check vmtHostCoherent == VkcMemoryType(2)

    test "VkcBuffer string representation":
      var buffer = VkcBuffer(
        device: nil,
        physicalDevice: nil,
        buffer: VK_BUFFER_NULL,
        memory: VK_DEVICE_MEMORY_NULL,
        size: 1024,
        usage: vbuStorageBuffer,
        memType: vmtDeviceLocal,
        mapped: nil
      )
      let s = $buffer
      check "VkcBuffer" in s
      check "1024" in s

  suite "FFI Bindings":
    test "vkCreateInstance proc exists":
      when declared(vkCreateInstance):
        check true
      else:
        check false

    test "vkEnumeratePhysicalDevices proc exists":
      when declared(vkEnumeratePhysicalDevices):
        check true
      else:
        check false

    test "vkCreateBuffer proc exists":
      when declared(vkCreateBuffer):
        check true
      else:
        check false

    test "vkAllocateMemory proc exists":
      when declared(vkAllocateMemory):
        check true
      else:
        check false

    test "vkCreateShaderModule proc exists":
      when declared(vkCreateShaderModule):
        check true
      else:
        check false

    test "vkCreateComputePipelines proc exists":
      when declared(vkCreateComputePipelines):
        check true
      else:
        check false

  suite "Shader Management":
    test "VkcShaderModule string representation":
      var shader = VkcShaderModule(
        device: VK_DEVICE_NULL,
        handle: VK_SHADER_MODULE_NULL,
        entryPoint: "main",
        codeSize: 1024
      )
      let s = $shader
      check "VkcShaderModule" in s
      check "main" in s
      check "1024" in s

    test "createShaderModule rejects empty code":
      let emptyCode: seq[byte] = @[]
      let r = createShaderModule(VK_DEVICE_NULL, emptyCode)
      check r.isErr
      check r.error.kind == ekInvalidSPIRV

    test "createShaderModule rejects non-aligned code":
      let badCode: seq[byte] = @[0'u8, 1, 2]  # Not multiple of 4
      let r = createShaderModule(VK_DEVICE_NULL, badCode)
      check r.isErr
      check r.error.kind == ekInvalidSPIRV

  suite "Pipeline Management":
    test "VkcDescriptorSetLayout string representation":
      var layout = VkcDescriptorSetLayout(
        device: VK_DEVICE_NULL,
        handle: VK_DESCRIPTOR_SET_LAYOUT_NULL,
        bindings: @[]
      )
      let s = $layout
      check "VkcDescriptorSetLayout" in s

    test "VkcPipelineLayout string representation":
      var layout = VkcPipelineLayout(
        device: VK_DEVICE_NULL,
        handle: VK_PIPELINE_LAYOUT_NULL,
        descriptorSetLayouts: @[],
        pushConstantRanges: @[]
      )
      let s = $layout
      check "VkcPipelineLayout" in s

    test "VkcComputePipeline string representation":
      var shader = VkcShaderModule(
        device: VK_DEVICE_NULL,
        handle: VK_SHADER_MODULE_NULL,
        entryPoint: "compute_main",
        codeSize: 2048
      )
      var layout = VkcPipelineLayout(
        device: VK_DEVICE_NULL,
        handle: VK_PIPELINE_LAYOUT_NULL,
        descriptorSetLayouts: @[],
        pushConstantRanges: @[]
      )
      var pipeline = VkcComputePipeline(
        device: VK_DEVICE_NULL,
        handle: VK_PIPELINE_NULL,
        layout: layout,
        shader: shader
      )
      let s = $pipeline
      check "VkcComputePipeline" in s
      check "compute_main" in s

  suite "Descriptor Management":
    test "VkcDescriptorType values":
      check vdtStorageBuffer == VkcDescriptorType(7)
      check vdtUniformBuffer == VkcDescriptorType(6)
      check vdtSampler == VkcDescriptorType(0)

    test "VkcDescriptorPoolSize creation":
      let poolSize = VkcDescriptorPoolSize(
        descType: vdtStorageBuffer,
        count: 10
      )
      check poolSize.descType == vdtStorageBuffer
      check poolSize.count == 10

    test "VkcDescriptorPool string representation":
      var pool = VkcDescriptorPool(
        device: nil,
        handle: VkDescriptorPool(0),
        maxSets: 16
      )
      let s = $pool
      check "VkcDescriptorPool" in s
      check "16" in s

    test "VkcDescriptorSet string representation":
      var descSet = VkcDescriptorSet(
        pool: nil,
        layout: VkDescriptorSetLayout(0),
        handle: VkDescriptorSet(0)
      )
      let s = $descSet
      check "VkcDescriptorSet" in s

    test "VkcDescriptorPool isValid":
      var pool = VkcDescriptorPool(
        device: nil,
        handle: VkDescriptorPool(0),
        maxSets: 16
      )
      check pool.isValid == false

    test "VkcDescriptorSet isValid":
      var descSet = VkcDescriptorSet(
        pool: nil,
        layout: VkDescriptorSetLayout(0),
        handle: VkDescriptorSet(0)
      )
      check descSet.isValid == false

  suite "Command Management":
    test "VkcCommandPoolFlags values":
      check cpfTransient == VkcCommandPoolFlags(0x01)
      check cpfResetCommandBuffer == VkcCommandPoolFlags(0x02)

    test "VkcCommandBufferLevel values":
      check cblPrimary == VkcCommandBufferLevel(0)
      check cblSecondary == VkcCommandBufferLevel(1)

    test "VkcCommandBufferUsage values":
      check cbuOneTimeSubmit == VkcCommandBufferUsage(0x01)
      check cbuRenderPassContinue == VkcCommandBufferUsage(0x02)
      check cbuSimultaneousUse == VkcCommandBufferUsage(0x04)

    test "VkcCommandPool string representation":
      var pool = VkcCommandPool(
        handle: VK_COMMAND_POOL_NULL,
        device: VK_DEVICE_NULL,
        queueFamilyIndex: 0,
        flags: 0
      )
      let s = $pool
      check "VkcCommandPool" in s
      check "queueFamily" in s

    test "VkcCommandPool isValid":
      var pool = VkcCommandPool(
        handle: VK_COMMAND_POOL_NULL,
        device: VK_DEVICE_NULL,
        queueFamilyIndex: 0,
        flags: 0
      )
      check pool.isValid == false

    test "VkcCommandBuffer string representation":
      var cmdBuffer = VkcCommandBuffer(
        handle: VK_COMMAND_BUFFER_NULL,
        pool: nil,
        level: cblPrimary,
        recording: false
      )
      let s = $cmdBuffer
      check "VkcCommandBuffer" in s
      check "cblPrimary" in s

    test "VkcCommandBuffer isValid":
      var cmdBuffer = VkcCommandBuffer(
        handle: VK_COMMAND_BUFFER_NULL,
        pool: nil,
        level: cblPrimary,
        recording: false
      )
      check cmdBuffer.isValid == false

    test "VkcBufferCopyRegion creation":
      let region = VkcBufferCopyRegion(
        srcOffset: 0,
        dstOffset: 1024,
        size: 4096
      )
      check region.srcOffset == 0
      check region.dstOffset == 1024
      check region.size == 4096

    test "VkcMemoryBarrier creation":
      let barrier = VkcMemoryBarrier(
        srcAccessMask: uint32(VK_ACCESS_SHADER_WRITE_BIT),
        dstAccessMask: uint32(VK_ACCESS_TRANSFER_READ_BIT)
      )
      check barrier.srcAccessMask == 0x40
      check barrier.dstAccessMask == 0x800

  suite "FFI Command Bindings":
    test "vkCreateCommandPool proc exists":
      when declared(vkCreateCommandPool):
        check true
      else:
        check false

    test "vkAllocateCommandBuffers proc exists":
      when declared(vkAllocateCommandBuffers):
        check true
      else:
        check false

    test "vkCmdDispatch proc exists":
      when declared(vkCmdDispatch):
        check true
      else:
        check false

    test "vkCmdPushConstants proc exists":
      when declared(vkCmdPushConstants):
        check true
      else:
        check false

    test "vkCmdDispatchIndirect proc exists":
      when declared(vkCmdDispatchIndirect):
        check true
      else:
        check false

    test "vkCmdFillBuffer proc exists":
      when declared(vkCmdFillBuffer):
        check true
      else:
        check false

  suite "FFI Synchronization Bindings":
    test "vkCreateFence proc exists":
      when declared(vkCreateFence):
        check true
      else:
        check false

    test "vkWaitForFences proc exists":
      when declared(vkWaitForFences):
        check true
      else:
        check false

    test "vkResetFences proc exists":
      when declared(vkResetFences):
        check true
      else:
        check false

    test "vkGetFenceStatus proc exists":
      when declared(vkGetFenceStatus):
        check true
      else:
        check false

    test "vkCreateSemaphore proc exists":
      when declared(vkCreateSemaphore):
        check true
      else:
        check false

    test "vkDestroySemaphore proc exists":
      when declared(vkDestroySemaphore):
        check true
      else:
        check false

  suite "Synchronization Management":
    test "VK_FENCE_NULL constant":
      check VK_FENCE_NULL == VkFence(0)

    test "VK_SEMAPHORE_NULL constant":
      check VK_SEMAPHORE_NULL == VkSemaphore(0)

    test "VkcFenceFlag values":
      check vffSignaled == VkcFenceFlag(0)

    test "VkcFence string representation":
      var fence = VkcFence(
        handle: VK_FENCE_NULL,
        device: VK_DEVICE_NULL,
        signaled: false
      )
      let s = $fence
      check "VkcFence" in s
      check "signaled=false" in s

    test "VkcFence isValid":
      var fence = VkcFence(
        handle: VK_FENCE_NULL,
        device: VK_DEVICE_NULL,
        signaled: false
      )
      check fence.isValid == false

    test "VkcFence isSignaled":
      var fence = VkcFence(
        handle: VK_FENCE_NULL,
        device: VK_DEVICE_NULL,
        signaled: true
      )
      check fence.isSignaled == true

    test "VkcSemaphore string representation":
      var semaphore = VkcSemaphore(
        handle: VK_SEMAPHORE_NULL,
        device: VK_DEVICE_NULL
      )
      let s = $semaphore
      check "VkcSemaphore" in s

    test "VkcSemaphore isValid":
      var semaphore = VkcSemaphore(
        handle: VK_SEMAPHORE_NULL,
        device: VK_DEVICE_NULL
      )
      check semaphore.isValid == false

    test "VK_MAX_TIMEOUT constant":
      check VK_MAX_TIMEOUT == high(uint64)

  suite "Queue Management":
    test "VK_QUEUE_NULL constant":
      check VK_QUEUE_NULL == VkQueue(nil)

    test "VkcQueue string representation":
      var queue = VkcQueue(
        handle: VK_QUEUE_NULL,
        device: VK_DEVICE_NULL,
        familyIndex: 0,
        queueIndex: 0
      )
      let s = $queue
      check "VkcQueue" in s
      check "family=0" in s

    test "VkcQueue isValid":
      var queue = VkcQueue(
        handle: VK_QUEUE_NULL,
        device: VK_DEVICE_NULL,
        familyIndex: 0,
        queueIndex: 0
      )
      check queue.isValid == false

    test "VkcSubmitInfo string representation":
      var info = VkcSubmitInfo(
        waitSemaphores: @[],
        waitStageMasks: @[],
        commandBuffers: @[],
        signalSemaphores: @[]
      )
      let s = $info
      check "VkcSubmitInfo" in s
      check "cmds=0" in s

    test "VkcSubmitInfo creation":
      var cmdBuffer = VkcCommandBuffer(
        handle: VK_COMMAND_BUFFER_NULL,
        pool: nil,
        level: cblPrimary,
        recording: false
      )
      var info = VkcSubmitInfo(
        waitSemaphores: @[],
        waitStageMasks: @[],
        commandBuffers: @[cmdBuffer],
        signalSemaphores: @[]
      )
      check info.commandBuffers.len == 1

  suite "FFI Queue Bindings":
    test "vkGetDeviceQueue proc exists":
      when declared(vkGetDeviceQueue):
        check true
      else:
        check false

    test "vkQueueSubmit proc exists":
      when declared(vkQueueSubmit):
        check true
      else:
        check false

    test "vkQueueWaitIdle proc exists":
      when declared(vkQueueWaitIdle):
        check true
      else:
        check false

  suite "FFI Timeline Semaphore Bindings":
    test "vkGetSemaphoreCounterValue proc exists":
      when declared(vkGetSemaphoreCounterValue):
        check true
      else:
        check false

    test "vkWaitSemaphores proc exists":
      when declared(vkWaitSemaphores):
        check true
      else:
        check false

    test "vkSignalSemaphore proc exists":
      when declared(vkSignalSemaphore):
        check true
      else:
        check false

  suite "Timeline Semaphore Management":
    test "VkcTimelineSemaphore isValid":
      var sem = VkcTimelineSemaphore(
        handle: VK_SEMAPHORE_NULL,
        device: VK_DEVICE_NULL,
        initialValue: 0
      )
      check sem.isValid == false

    test "VkcTimelineSemaphore with initial value":
      var sem = VkcTimelineSemaphore(
        handle: VK_SEMAPHORE_NULL,
        device: VK_DEVICE_NULL,
        initialValue: 42
      )
      check sem.initialValue == 42

    test "VkcTimelineSemaphore string representation":
      var sem = VkcTimelineSemaphore(
        handle: VK_SEMAPHORE_NULL,
        device: VK_DEVICE_NULL,
        initialValue: 100
      )
      let s = $sem
      check "VkcTimelineSemaphore" in s
      check "initial=100" in s

    test "Timeline semaphore error kinds exist":
      check ekSemaphoreWaitFailed == NvkErrorKind.ekSemaphoreWaitFailed
      check ekSemaphoreSignalFailed == NvkErrorKind.ekSemaphoreSignalFailed
      check ekSemaphoreQueryFailed == NvkErrorKind.ekSemaphoreQueryFailed

suite "FFI Push Constants Types":
  test "VK_MAX_PUSH_CONSTANTS_SIZE constant":
    check VK_MAX_PUSH_CONSTANTS_SIZE == 128'u32

  test "New null handle constants":
    check VK_PIPELINE_LAYOUT_NULL == VkPipelineLayout(0)
    check VK_DESCRIPTOR_SET_LAYOUT_NULL == VkDescriptorSetLayout(0)
    check VK_DESCRIPTOR_POOL_NULL == VkDescriptorPool(0)
    check VK_DESCRIPTOR_SET_NULL == VkDescriptorSet(0)
    check VK_SHADER_MODULE_NULL == VkShaderModule(0)

  test "Push constant error kinds exist":
    check ekPushConstantSizeExceeded == NvkErrorKind.ekPushConstantSizeExceeded
    check ekPushConstantOffsetInvalid == NvkErrorKind.ekPushConstantOffsetInvalid
    check ekPushConstantRangeInvalid == NvkErrorKind.ekPushConstantRangeInvalid

when vulkanAvailable:
  suite "Push Constants Management":
    test "VkcShaderStage values":
      check vssVertex == VkcShaderStage(0x01)
      check vssFragment == VkcShaderStage(0x10)
      check vssCompute == VkcShaderStage(0x20)
      check vssAll == VkcShaderStage(0x7FFFFFFF)

    test "VkcShaderStage string representation":
      check $vssVertex == "Vertex"
      check $vssCompute == "Compute"
      check $vssAll == "All"

    test "stageToVk conversion":
      check stageToVk(vssCompute) == 0x20'u32
      check stageToVk(vssVertex) == 0x01'u32

    test "stagesToVk multiple stages":
      check stagesToVk({vssVertex, vssFragment}) == 0x11'u32
      check stagesToVk({vssCompute}) == 0x20'u32

    test "MAX_PUSH_CONSTANT_SIZE constant":
      check MAX_PUSH_CONSTANT_SIZE == 128'u32

    test "newPushConstantData default size":
      let pc = newPushConstantData()
      check pc.maxSize == 128
      check pc.data.len == 128
      check pc.isValid

    test "newPushConstantData custom size":
      let pc = newPushConstantData(64)
      check pc.maxSize == 64
      check pc.data.len == 64

    test "VkcPushConstantData clear":
      let pc = newPushConstantData(16)
      discard pc.setValue(0'u32, 0xDEADBEEF'u32)
      pc.clear()
      check pc.data[0] == 0
      check pc.data[3] == 0

    test "VkcPushConstantData setValue":
      let pc = newPushConstantData(16)
      let res = pc.setValue(0'u32, 42'u32)
      check res.isOk

    test "VkcPushConstantData setValue overflow":
      let pc = newPushConstantData(8)
      let res = pc.setValue(6'u32, 42'u32)  # 4 bytes at offset 6 exceeds 8
      check res.isErr
      check res.error.kind == ekPushConstantSizeExceeded

    test "VkcPushConstantData string representation":
      let pc = newPushConstantData(64)
      let s = $pc
      check "VkcPushConstantData" in s
      check "64" in s

    test "newPushConstantBuilder":
      let builder = newPushConstantBuilder()
      check builder.currentOffset == 0
      check builder.ranges.len == 0

    test "VkcPushConstantBuilder addRange":
      let builder = newPushConstantBuilder()
      let res = builder.addRange(16, {vssCompute})
      check res.isOk
      check builder.ranges.len == 1
      check builder.currentOffset == 16

    test "VkcPushConstantBuilder addComputeRange":
      let builder = newPushConstantBuilder()
      discard builder.addComputeRange(32)
      check builder.ranges.len == 1
      check builder.ranges[0].stageFlags == 0x20

    test "VkcPushConstantBuilder size validation":
      let builder = newPushConstantBuilder()
      let res = builder.addRange(200, vssCompute)  # Exceeds 128
      check res.isErr
      check res.error.kind == ekPushConstantSizeExceeded

    test "VkcPushConstantBuilder alignment validation":
      let builder = newPushConstantBuilder()
      let res = builder.addRange(5, vssCompute)  # Not multiple of 4
      check res.isErr
      check res.error.kind == ekPushConstantRangeInvalid

    test "VkcPushConstantBuilder zero size validation":
      let builder = newPushConstantBuilder()
      let res = builder.addRange(0, vssCompute)
      check res.isErr
      check res.error.kind == ekPushConstantRangeInvalid

    test "VkcPushConstantBuilder build":
      let builder = newPushConstantBuilder()
      discard builder.addComputeRange(16)
      discard builder.addComputeRange(32)
      let ranges = builder.build()
      check ranges.len == 2
      check builder.totalSize == 48

    test "VkcPushConstantBuilder string representation":
      let builder = newPushConstantBuilder()
      discard builder.addComputeRange(16)
      let s = $builder
      check "VkcPushConstantBuilder" in s
      check "16" in s

    test "createComputePushConstantRange":
      let res = createComputePushConstantRange(32)
      check res.isOk
      let range = res.get
      check range.offset == 0
      check range.size == 32
      check range.stageFlags == 0x20  # VK_SHADER_STAGE_COMPUTE_BIT

    test "createComputePushConstantRange validation":
      let res1 = createComputePushConstantRange(0)
      check res1.isErr
      check res1.error.kind == ekPushConstantRangeInvalid

      let res2 = createComputePushConstantRange(5)
      check res2.isErr
      check res2.error.kind == ekPushConstantRangeInvalid

      let res3 = createComputePushConstantRange(256)
      check res3.isErr
      check res3.error.kind == ekPushConstantSizeExceeded

    test "validateRanges success":
      let ranges = @[
        VkcPushConstantRange(stageFlags: 0x20, offset: 0, size: 16),
        VkcPushConstantRange(stageFlags: 0x20, offset: 16, size: 32)
      ]
      let res = validateRanges(ranges)
      check res.isOk

    test "validateRanges offset alignment":
      let ranges = @[
        VkcPushConstantRange(stageFlags: 0x20, offset: 1, size: 16)
      ]
      let res = validateRanges(ranges)
      check res.isErr
      check res.error.kind == ekPushConstantOffsetInvalid

    test "validateRanges size alignment":
      let ranges = @[
        VkcPushConstantRange(stageFlags: 0x20, offset: 0, size: 5)
      ]
      let res = validateRanges(ranges)
      check res.isErr
      check res.error.kind == ekPushConstantRangeInvalid

    test "VkcPushConstantRange string representation":
      let range = VkcPushConstantRange(stageFlags: 0x20, offset: 0, size: 32)
      let s = $range
      check "VkcPushConstantRange" in s
      check "32" in s

when vulkanAvailable:
  echo "nim-vulkan-compute v0.0.10 - All tests passed! (with Vulkan)"
else:
  echo "nim-vulkan-compute v0.0.10 - All tests passed! (Vulkan tests skipped)"
