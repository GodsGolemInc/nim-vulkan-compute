## Vulkan Compute Error Handling

import ffi/types

type
  NvkErrorKind* = enum
    ekNotReady = "Not ready"
    ekInstanceCreationFailed = "Instance creation failed"
    ekNoSuitableDevice = "No suitable device"
    ekEnumerationFailed = "Enumeration failed"
    ekOutOfHostMemory = "Out of host memory"
    ekOutOfDeviceMemory = "Out of device memory"
    ekMemoryMapFailed = "Memory map failed"
    ekMemoryAllocationFailed = "Memory allocation failed"
    ekBufferCreationFailed = "Buffer creation failed"
    ekInvalidSize = "Invalid size"
    ekShaderCompilationFailed = "Shader compilation failed"
    ekPipelineCreationFailed = "Pipeline creation failed"
    ekInvalidSPIRV = "Invalid SPIR-V"
    ekDescriptorPoolCreationFailed = "Descriptor pool creation failed"
    ekDescriptorSetAllocationFailed = "Descriptor set allocation failed"
    ekDescriptorPoolResetFailed = "Descriptor pool reset failed"
    ekCommandPoolCreationFailed = "Command pool creation failed"
    ekCommandPoolResetFailed = "Command pool reset failed"
    ekCommandBufferAllocationFailed = "Command buffer allocation failed"
    ekCommandBufferBeginFailed = "Command buffer begin failed"
    ekCommandBufferEndFailed = "Command buffer end failed"
    ekCommandBufferFailed = "Command buffer failed"
    ekSubmissionFailed = "Submission failed"
    ekFenceCreationFailed = "Fence creation failed"
    ekFenceWaitFailed = "Fence wait failed"
    ekFenceResetFailed = "Fence reset failed"
    ekSemaphoreCreationFailed = "Semaphore creation failed"
    ekSemaphoreWaitFailed = "Semaphore wait failed"
    ekSemaphoreSignalFailed = "Semaphore signal failed"
    ekSemaphoreQueryFailed = "Semaphore query failed"
    ekTimeout = "Timeout"
    ekDeviceLost = "Device lost"
    ekValidationError = "Validation error"

    # Push constant errors
    ekPushConstantSizeExceeded = "Push constant size exceeded"
    ekPushConstantOffsetInvalid = "Push constant offset invalid"
    ekPushConstantRangeInvalid = "Push constant range invalid"

    ekUnknown = "Unknown Vulkan error"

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

proc ok*[T](value: T): NvkResult[T] =
  NvkResult[T](isOk: true, value: value)

proc ok*(): NvkResult[void] =
  NvkResult[void](isOk: true)

proc err*[T](kind: NvkErrorKind, message: string = "",
             vkResult: VkResult = VK_SUCCESS): NvkResult[T] =
  let msg = if message.len > 0: message else: $kind
  NvkResult[T](isOk: false, error: NvkError(kind: kind, message: msg, vkResult: vkResult))

proc err*[T](e: NvkError): NvkResult[T] =
  NvkResult[T](isOk: false, error: e)

proc isErr*[T](r: NvkResult[T]): bool = not r.isOk

proc get*[T](r: NvkResult[T]): T =
  if r.isOk: r.value
  else: raise newException(ValueError, "NvkResult error: " & r.error.message)

proc getOr*[T](r: NvkResult[T], default: T): T =
  if r.isOk: r.value else: default

proc map*[T, U](r: NvkResult[T], f: proc(v: T): U): NvkResult[U] =
  if r.isOk: ok(f(r.value)) else: err[U](r.error)

proc flatMap*[T, U](r: NvkResult[T], f: proc(v: T): NvkResult[U]): NvkResult[U] =
  if r.isOk: f(r.value) else: err[U](r.error)

proc vkResultToNvk*(vr: VkResult): NvkResult[void] =
  case vr
  of VK_SUCCESS: ok()
  of VK_NOT_READY: err[void](ekNotReady, vkResult = vr)
  of VK_TIMEOUT: err[void](ekTimeout, vkResult = vr)
  of VK_ERROR_OUT_OF_HOST_MEMORY: err[void](ekOutOfHostMemory, vkResult = vr)
  of VK_ERROR_OUT_OF_DEVICE_MEMORY: err[void](ekOutOfDeviceMemory, vkResult = vr)
  of VK_ERROR_MEMORY_MAP_FAILED: err[void](ekMemoryMapFailed, vkResult = vr)
  of VK_ERROR_DEVICE_LOST: err[void](ekDeviceLost, vkResult = vr)
  of VK_ERROR_INITIALIZATION_FAILED: err[void](ekInstanceCreationFailed, vkResult = vr)
  of VK_ERROR_VALIDATION_FAILED_EXT: err[void](ekValidationError, vkResult = vr)
  else: err[void](ekUnknown, "Vulkan error: " & $vr, vr)

proc vkResultToNvk*[T](vr: VkResult, value: T): NvkResult[T] =
  if vr == VK_SUCCESS: ok(value)
  else: err[T](vkResultToNvk(vr).error)

template checkVk*(call: VkResult): NvkResult[void] =
  vkResultToNvk(call)

proc `$`*(e: NvkError): string =
  result = $e.kind
  if e.message.len > 0 and e.message != $e.kind:
    result &= ": " & e.message
  if e.vkResult != VK_SUCCESS:
    result &= " [" & $e.vkResult & "]"

proc `$`*[T](r: NvkResult[T]): string =
  if r.isOk:
    when T is void: "Ok()" else: "Ok(" & $r.value & ")"
  else: "Err(" & $r.error & ")"
