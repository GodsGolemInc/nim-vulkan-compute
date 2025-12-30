## Vulkan Push Constants Management
##
## High-level API for Vulkan push constants operations.
## Push constants provide a way to quickly pass small amounts of data to shaders.

import strutils
import ffi/types
import ffi/vulkan
import errors

type
  VkcShaderStage* = enum
    ## Shader stage flags for push constants
    vssVertex = 0x01
    vssTessellationControl = 0x02
    vssTessellationEvaluation = 0x04
    vssGeometry = 0x08
    vssFragment = 0x10
    vssCompute = 0x20
    vssAllGraphics = 0x1F
    vssAll = 0x7FFFFFFF

  VkcPushConstantRange* = object
    ## Defines a push constant range for pipeline layout
    stageFlags*: uint32
    offset*: uint32
    size*: uint32

  VkcPushConstantData* = ref object
    ## Container for push constant data with automatic alignment
    data*: seq[byte]
    maxSize*: uint32
    ranges*: seq[VkcPushConstantRange]

  VkcPushConstantBuilder* = ref object
    ## Builder for constructing push constant ranges
    ranges*: seq[VkcPushConstantRange]
    currentOffset*: uint32

const
  MAX_PUSH_CONSTANT_SIZE* = 128'u32  ## Vulkan minimum guarantee

proc stageToVk*(stage: VkcShaderStage): uint32 =
  ## Convert shader stage to Vulkan flags
  uint32(stage)

proc stagesToVk*(stages: set[VkcShaderStage]): uint32 =
  ## Convert multiple shader stages to Vulkan flags
  result = 0
  for s in stages:
    result = result or stageToVk(s)

proc newPushConstantData*(maxSize: uint32 = MAX_PUSH_CONSTANT_SIZE): VkcPushConstantData =
  ## Create a new push constant data container.
  VkcPushConstantData(
    data: newSeq[byte](maxSize),
    maxSize: maxSize,
    ranges: @[]
  )

proc clear*(pc: VkcPushConstantData) =
  ## Clear all data.
  for i in 0..<pc.data.len:
    pc.data[i] = 0

proc setBytes*(pc: VkcPushConstantData, offset: uint32, data: openArray[byte]): NvkResult[void] =
  ## Set raw bytes at offset.
  if offset + uint32(data.len) > pc.maxSize:
    return err[void](ekPushConstantSizeExceeded,
      "Offset " & $offset & " + size " & $data.len & " exceeds max size " & $pc.maxSize)

  for i, b in data:
    pc.data[offset.int + i] = b
  ok()

proc setValue*[T](pc: VkcPushConstantData, offset: uint32, value: T): NvkResult[void] =
  ## Set a typed value at offset.
  if offset + uint32(sizeof(T)) > pc.maxSize:
    return err[void](ekPushConstantSizeExceeded,
      "Value of size " & $sizeof(T) & " at offset " & $offset & " exceeds max size " & $pc.maxSize)

  let bytes = cast[ptr UncheckedArray[byte]](unsafeAddr value)
  for i in 0..<sizeof(T):
    pc.data[offset.int + i] = bytes[i]
  ok()

proc getDataPtr*(pc: VkcPushConstantData): pointer =
  ## Get pointer to data for FFI.
  if pc.data.len > 0:
    addr pc.data[0]
  else:
    nil

proc size*(pc: VkcPushConstantData): uint32 =
  ## Get current data size.
  pc.maxSize

proc isValid*(pc: VkcPushConstantData): bool =
  ## Check if data is valid.
  pc.data.len > 0

proc newPushConstantBuilder*(): VkcPushConstantBuilder =
  ## Create a new push constant range builder.
  VkcPushConstantBuilder(
    ranges: @[],
    currentOffset: 0
  )

proc addRange*(builder: VkcPushConstantBuilder, size: uint32,
               stages: set[VkcShaderStage]): NvkResult[VkcPushConstantBuilder] =
  ## Add a range for specific shader stages.
  if builder.currentOffset + size > MAX_PUSH_CONSTANT_SIZE:
    return err[VkcPushConstantBuilder](ekPushConstantSizeExceeded,
      "Total size would exceed " & $MAX_PUSH_CONSTANT_SIZE & " bytes")

  if size == 0:
    return err[VkcPushConstantBuilder](ekPushConstantRangeInvalid,
      "Size must be greater than 0")

  # Size must be a multiple of 4 for Vulkan
  if size mod 4 != 0:
    return err[VkcPushConstantBuilder](ekPushConstantRangeInvalid,
      "Size must be a multiple of 4 bytes")

  builder.ranges.add(VkcPushConstantRange(
    stageFlags: stagesToVk(stages),
    offset: builder.currentOffset,
    size: size
  ))
  builder.currentOffset += size
  ok(builder)

proc addRange*(builder: VkcPushConstantBuilder, size: uint32,
               stage: VkcShaderStage = vssCompute): NvkResult[VkcPushConstantBuilder] =
  ## Add a range for a single shader stage.
  builder.addRange(size, {stage})

proc addComputeRange*(builder: VkcPushConstantBuilder,
                      size: uint32): NvkResult[VkcPushConstantBuilder] =
  ## Add a range for compute shader.
  builder.addRange(size, {vssCompute})

proc addGraphicsRange*(builder: VkcPushConstantBuilder,
                       size: uint32): NvkResult[VkcPushConstantBuilder] =
  ## Add a range for all graphics stages.
  builder.addRange(size, {vssAllGraphics})

proc addAllStagesRange*(builder: VkcPushConstantBuilder,
                        size: uint32): NvkResult[VkcPushConstantBuilder] =
  ## Add a range for all shader stages.
  builder.addRange(size, {vssAll})

proc build*(builder: VkcPushConstantBuilder): seq[VkcPushConstantRange] =
  ## Get the built ranges.
  builder.ranges

proc totalSize*(builder: VkcPushConstantBuilder): uint32 =
  ## Get total size of all ranges.
  builder.currentOffset

proc rangeCount*(builder: VkcPushConstantBuilder): int =
  ## Get number of ranges.
  builder.ranges.len

proc validateRanges*(ranges: seq[VkcPushConstantRange]): NvkResult[void] =
  ## Validate push constant ranges for Vulkan requirements.
  var totalSize: uint32 = 0

  for i, r in ranges:
    # Check alignment
    if r.offset mod 4 != 0:
      return err[void](ekPushConstantOffsetInvalid,
        "Range " & $i & " offset " & $r.offset & " is not 4-byte aligned")

    if r.size mod 4 != 0:
      return err[void](ekPushConstantRangeInvalid,
        "Range " & $i & " size " & $r.size & " is not a multiple of 4")

    if r.size == 0:
      return err[void](ekPushConstantRangeInvalid,
        "Range " & $i & " has zero size")

    totalSize = max(totalSize, r.offset + r.size)

  if totalSize > MAX_PUSH_CONSTANT_SIZE:
    return err[void](ekPushConstantSizeExceeded,
      "Total size " & $totalSize & " exceeds maximum " & $MAX_PUSH_CONSTANT_SIZE)

  ok()

proc createComputePushConstantRange*(size: uint32): NvkResult[VkcPushConstantRange] =
  ## Create a simple push constant range for compute shaders.
  if size == 0:
    return err[VkcPushConstantRange](ekPushConstantRangeInvalid, "Size must be > 0")
  if size mod 4 != 0:
    return err[VkcPushConstantRange](ekPushConstantRangeInvalid,
      "Size must be a multiple of 4")
  if size > MAX_PUSH_CONSTANT_SIZE:
    return err[VkcPushConstantRange](ekPushConstantSizeExceeded)

  ok(VkcPushConstantRange(
    stageFlags: uint32(VK_SHADER_STAGE_COMPUTE_BIT),
    offset: 0,
    size: size
  ))

proc cmdPushConstantsRaw*(cmdBuffer: VkCommandBuffer, layout: VkPipelineLayout,
                          stageFlags: uint32, offset: uint32,
                          data: pointer, size: uint32) =
  ## Push raw constants to shader stages.
  vkCmdPushConstants(cmdBuffer, layout, stageFlags, offset, size, data)

proc cmdPushConstants*(cmdBuffer: VkCommandBuffer, layout: VkPipelineLayout,
                       data: VkcPushConstantData, stages: set[VkcShaderStage] = {vssCompute}) =
  ## Push all constants data to specified stages.
  vkCmdPushConstants(cmdBuffer, layout, stagesToVk(stages),
                     0, data.maxSize, data.getDataPtr())

proc cmdPushConstantsRange*(cmdBuffer: VkCommandBuffer, layout: VkPipelineLayout,
                            data: VkcPushConstantData, range: VkcPushConstantRange) =
  ## Push constants for a specific range.
  let dataPtr = cast[pointer](cast[uint](data.getDataPtr()) + range.offset)
  vkCmdPushConstants(cmdBuffer, layout, range.stageFlags,
                     range.offset, range.size, dataPtr)

proc `$`*(stage: VkcShaderStage): string =
  case stage
  of vssVertex: "Vertex"
  of vssTessellationControl: "TessControl"
  of vssTessellationEvaluation: "TessEval"
  of vssGeometry: "Geometry"
  of vssFragment: "Fragment"
  of vssCompute: "Compute"
  of vssAllGraphics: "AllGraphics"
  of vssAll: "All"

proc `$`*(range: VkcPushConstantRange): string =
  "VkcPushConstantRange(offset=" & $range.offset &
    ", size=" & $range.size &
    ", stages=0x" & $range.stageFlags.toHex & ")"

proc `$`*(pc: VkcPushConstantData): string =
  "VkcPushConstantData(size=" & $pc.maxSize &
    ", ranges=" & $pc.ranges.len & ")"

proc `$`*(builder: VkcPushConstantBuilder): string =
  "VkcPushConstantBuilder(ranges=" & $builder.ranges.len &
    ", totalSize=" & $builder.currentOffset & ")"
