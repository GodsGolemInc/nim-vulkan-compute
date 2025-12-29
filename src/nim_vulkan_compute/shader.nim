## Vulkan Shader Module Management
##
## High-level API for Vulkan shader (SPIR-V) operations.

import ffi/types
import ffi/vulkan
import errors

type
  VkcShaderModule* = ref object
    device*: VkDevice
    handle*: VkShaderModule
    entryPoint*: string
    codeSize*: int

proc createShaderModule*(device: VkDevice, spirvCode: openArray[byte],
                         entryPoint: string = "main"): NvkResult[VkcShaderModule] =
  ## Create a shader module from SPIR-V code.
  if spirvCode.len == 0:
    return err[VkcShaderModule](ekInvalidSPIRV, "Empty SPIR-V code")

  if spirvCode.len mod 4 != 0:
    return err[VkcShaderModule](ekInvalidSPIRV, "SPIR-V code size must be multiple of 4")

  # Simplified creation - full implementation needs VkShaderModuleCreateInfo
  # This is for structure verification only
  var shaderModule: VkShaderModule = VK_SHADER_MODULE_NULL

  # Note: Actual creation requires vkCreateShaderModule with proper create info
  # let res = vkCreateShaderModule(device, addr createInfo, nil, addr shaderModule)

  ok(VkcShaderModule(
    device: device,
    handle: shaderModule,
    entryPoint: entryPoint,
    codeSize: spirvCode.len
  ))

proc createShaderModuleFromFile*(device: VkDevice, path: string,
                                  entryPoint: string = "main"): NvkResult[VkcShaderModule] =
  ## Create a shader module from a SPIR-V file.
  try:
    let code = readFile(path)
    createShaderModule(device, cast[seq[byte]](code), entryPoint)
  except IOError as e:
    err[VkcShaderModule](ekShaderCompilationFailed, "Failed to read shader file: " & e.msg)

proc destroy*(shader: VkcShaderModule) =
  ## Destroy a shader module.
  if shader.handle != VK_SHADER_MODULE_NULL:
    vkDestroyShaderModule(shader.device, shader.handle, nil)

proc `$`*(shader: VkcShaderModule): string =
  "VkcShaderModule(entryPoint=" & shader.entryPoint & ", codeSize=" & $shader.codeSize & ")"
