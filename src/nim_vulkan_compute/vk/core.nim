## A Vulkan GPU for computing, with nothing above it: opened, its memory, its pipelines, and
## dispatches that are recorded and waited for. Nim 2 and nimony both compile
## this file; `backend` puts nim-compute's interface on it.
##
## - Kernels read their arguments through buffer device addresses. A dispatch pushes one thing,
##   the 8-byte address of its argument block.
## - Memory is seen by the host and by the kernels (decision 6).
## - A proc that returns false has said why in `problem` and what kind of trouble in `fault`.
## - One thread at a time.

when defined(nimony):
  {.feature: "lenientnils".}    # as in Nim 2, for this module
  {.feature: "lenientAliasing".}

import std/dynlib
import ./api
import ./rules

type
  Fault* = enum
    noFault
    deviceFault                 ## there is no Vulkan, no GPU that will do, or it did not open
    memoryFault                 ## the GPU gave no memory
    kernelFault                 ## the kernel is no SPIR-V
    callFault                   ## Vulkan refused something else
    stuckFault                  ## the GPU did not finish in time, now or before

  Memory* = object
    buffer*, memory*: uint64
    address*: uint64            ## what kernels read it by
    host*: pointer              ## what this program reads it by
    bytes*: int

  Pipeline* = object
    module*, pipeline*: uint64

  Core* = object
    problem*: string
    fault*: Fault
    name*: string               ## of the GPU
    apiVersion*: uint32
    maxWorkGroupCount*: uint32  ## in every direction
    recording*: bool            ## dispatches were recorded and not waited for
    stuck: bool                 ## the GPU did not finish in time; it may still use the memory
    g: VulkanGlobal
    inst: VulkanInstanceApi
    d: VulkanDeviceApi
    instance, phys, device, queue, cmd: pointer
    family, memoryType: uint32
    layout, pool, fence: uint64

  Features = object
    ## The chain of feature structures, linked in place by `link`.
    base: VkPhysicalDeviceFeatures2
    address: VkPhysicalDeviceBufferDeviceAddressFeatures
    scalar: VkPhysicalDeviceScalarBlockLayoutFeatures
    storage8: VkPhysicalDevice8BitStorageFeatures
    storage16: VkPhysicalDevice16BitStorageFeatures
    int8: VkPhysicalDeviceShaderFloat16Int8Features

const
  requiredApi = vkMakeApiVersion(1, 2)
  discreteGpu = 2'i32
  cpuDevice = 4'i32
  portabilityEnumeration = "VK_KHR_portability_enumeration"
  portabilitySubset = "VK_KHR_portability_subset"
  # The names nim-vendor-lib's `systemDynlib("vulkan", ...)` gives (VKC-03 compares them),
  # written out because nimony does not compile that package.
  vulkanPattern =
    when defined(macosx):
      # The loader when one is installed, else MoltenVK itself (Homebrew's molten-vk installs no
      # loader); Homebrew's prefix is not on dlopen's default path on Apple silicon.
      "(libvulkan.1|libMoltenVK|/opt/homebrew/lib/libvulkan.1|/opt/homebrew/lib/libMoltenVK).dylib"
    elif defined(windows): "vulkan-1.dll"
    elif defined(android): "libvulkan.so"       # Android ships the loader under this name only
    else: "libvulkan.so(.1|)"

func libraryPattern*(): string = vulkanPattern
  ## The names tried.

proc failed(c: var Core; fault: Fault; why: string): bool =
  ## Always false, for `return`.
  c.fault = fault
  c.problem = "vulkan: " & why
  result = false

proc good(c: var Core; what: string; r: VkResult; fault = callFault): bool =
  result = r == vkSuccess
  if not result: result = failed(c, fault, what & " failed (VkResult " & $r & ")")

proc bound[T](found: pointer; into: var T): bool =
  ## An entry point the library returned as an untyped address, as the proc it is.
  result = found != nil
  if result: into = cast[T](found)   # untyped in C: no checked conversion exists

template ofInstance(c: var Core; symbol: untyped; into: untyped) =
  if not bound(c.g.getInstanceProcAddr(c.instance, symbol), into):
    return failed(c, deviceFault, "no entry point " & symbol)

template ofDevice(c: var Core; symbol: untyped; into: untyped) =
  if not bound(c.inst.getDeviceProcAddr(c.device, symbol), into):
    return failed(c, deviceFault, "no entry point " & symbol)

proc load(c: var Core): bool =
  var lib = default(LibHandle)
  when defined(nimony): lib = loadLibPattern(vulkanPattern)
  else:
    {.cast(raises: []).}: lib = loadLibPattern(vulkanPattern)
  if lib == nil: return failed(c, deviceFault, "cannot load " & vulkanPattern)
  if not bound(symAddr(lib, "vkGetInstanceProcAddr"), c.g.getInstanceProcAddr):
    return failed(c, deviceFault, "no entry point vkGetInstanceProcAddr")
  ofInstance(c, "vkCreateInstance", c.g.createInstance)
  ofInstance(c, "vkEnumerateInstanceExtensionProperties", c.g.enumerateInstanceExtensionProperties)
  result = true

proc bindInstance(c: var Core): bool =
  ofInstance(c, "vkDestroyInstance", c.inst.destroyInstance)
  ofInstance(c, "vkEnumeratePhysicalDevices", c.inst.enumeratePhysicalDevices)
  ofInstance(c, "vkGetPhysicalDeviceProperties", c.inst.getPhysicalDeviceProperties)
  ofInstance(c, "vkGetPhysicalDeviceQueueFamilyProperties", c.inst.getPhysicalDeviceQueueFamilyProperties)
  ofInstance(c, "vkGetPhysicalDeviceMemoryProperties", c.inst.getPhysicalDeviceMemoryProperties)
  ofInstance(c, "vkGetPhysicalDeviceFeatures2", c.inst.getPhysicalDeviceFeatures2)
  ofInstance(c, "vkGetPhysicalDeviceProperties2", c.inst.getPhysicalDeviceProperties2)
  ofInstance(c, "vkEnumerateDeviceExtensionProperties", c.inst.enumerateDeviceExtensionProperties)
  ofInstance(c, "vkCreateDevice", c.inst.createDevice)
  ofInstance(c, "vkGetDeviceProcAddr", c.inst.getDeviceProcAddr)
  result = true

proc bindDevice(c: var Core): bool =
  ofDevice(c, "vkGetDeviceQueue", c.d.getDeviceQueue)
  ofDevice(c, "vkDeviceWaitIdle", c.d.deviceWaitIdle)
  ofDevice(c, "vkCreateBuffer", c.d.createBuffer)
  ofDevice(c, "vkDestroyBuffer", c.d.destroyBuffer)
  ofDevice(c, "vkGetBufferMemoryRequirements", c.d.getBufferMemoryRequirements)
  ofDevice(c, "vkAllocateMemory", c.d.allocateMemory)
  ofDevice(c, "vkFreeMemory", c.d.freeMemory)
  ofDevice(c, "vkBindBufferMemory", c.d.bindBufferMemory)
  ofDevice(c, "vkMapMemory", c.d.mapMemory)
  ofDevice(c, "vkGetBufferDeviceAddress", c.d.getBufferDeviceAddress)
  ofDevice(c, "vkCreateShaderModule", c.d.createShaderModule)
  ofDevice(c, "vkDestroyShaderModule", c.d.destroyShaderModule)
  ofDevice(c, "vkCreatePipelineLayout", c.d.createPipelineLayout)
  ofDevice(c, "vkCreateComputePipelines", c.d.createComputePipelines)
  ofDevice(c, "vkDestroyPipeline", c.d.destroyPipeline)
  ofDevice(c, "vkCreateCommandPool", c.d.createCommandPool)
  ofDevice(c, "vkAllocateCommandBuffers", c.d.allocateCommandBuffers)
  ofDevice(c, "vkBeginCommandBuffer", c.d.beginCommandBuffer)
  ofDevice(c, "vkEndCommandBuffer", c.d.endCommandBuffer)
  ofDevice(c, "vkResetCommandBuffer", c.d.resetCommandBuffer)
  ofDevice(c, "vkCmdBindPipeline", c.d.cmdBindPipeline)
  ofDevice(c, "vkCmdPushConstants", c.d.cmdPushConstants)
  ofDevice(c, "vkCmdDispatch", c.d.cmdDispatch)
  ofDevice(c, "vkCmdPipelineBarrier", c.d.cmdPipelineBarrier)
  ofDevice(c, "vkCreateFence", c.d.createFence)
  ofDevice(c, "vkResetFences", c.d.resetFences)
  ofDevice(c, "vkWaitForFences", c.d.waitForFences)
  ofDevice(c, "vkQueueSubmit", c.d.queueSubmit)
  result = true

func textOf(chars: array[256, char]): string =
  result = ""
  for ch in chars:
    if ch == '\0': break
    result.add ch

func has(props: seq[VkExtensionProperties]; name: string): bool =
  result = false
  for p in props:
    if textOf(p.extensionName) == name: result = true

proc instanceHas(c: Core; name: string): bool =
  var count = 0'u32
  if c.g.enumerateInstanceExtensionProperties(nil, addr count, nil) != vkSuccess or count == 0'u32: return false
  var props = newSeq[VkExtensionProperties](int(count))
  if c.g.enumerateInstanceExtensionProperties(nil, addr count, addr props[0]) != vkSuccess: return false
  result = has(props, name)

proc deviceHas(c: Core; name: string): bool =
  var count = 0'u32
  if c.inst.enumerateDeviceExtensionProperties(c.phys, nil, addr count, nil) != vkSuccess or count == 0'u32: return false
  var props = newSeq[VkExtensionProperties](int(count))
  if c.inst.enumerateDeviceExtensionProperties(c.phys, nil, addr count, addr props[0]) != vkSuccess: return false
  result = has(props, name)

proc link(f: var Features) =
  f.base.sType = vkStructureTypePhysicalDeviceFeatures2
  f.address.sType = vkStructureTypePhysicalDeviceBufferDeviceAddressFeatures
  f.scalar.sType = vkStructureTypePhysicalDeviceScalarBlockLayoutFeatures
  f.storage8.sType = vkStructureTypePhysicalDevice8BitStorageFeatures
  f.storage16.sType = vkStructureTypePhysicalDevice16BitStorageFeatures
  f.int8.sType = vkStructureTypePhysicalDeviceShaderFloat16Int8Features
  f.base.pNext = addr f.address
  f.address.pNext = addr f.scalar
  f.scalar.pNext = addr f.storage8
  f.storage8.pNext = addr f.storage16
  f.storage16.pNext = addr f.int8
  f.int8.pNext = nil

func missing(f: Features; narrow: bool): string =
  ## The features the kernels use that the GPU lacks.
  result = ""
  if f.address.bufferDeviceAddress == 0'u32: result.add " bufferDeviceAddress"
  if f.scalar.scalarBlockLayout == 0'u32: result.add " scalarBlockLayout"
  if f.base.features.shaderInt64 == 0'u32: result.add " shaderInt64"
  if narrow:
    if f.storage8.storageBuffer8BitAccess == 0'u32: result.add " storageBuffer8BitAccess"
    if f.storage16.storageBuffer16BitAccess == 0'u32: result.add " storageBuffer16BitAccess"
    if f.int8.shaderInt8 == 0'u32: result.add " shaderInt8"
    if f.base.features.shaderInt16 == 0'u32: result.add " shaderInt16"

proc suits(c: var Core; phys: pointer; props: VkPhysicalDeviceProperties; narrow: bool; why: var string): bool =
  ## Whether kernels can run on `phys`; then `family` is its compute queue. Else `why` not.
  result = false
  let name = textOf(props.deviceName)
  if props.deviceType == cpuDevice:
    why = name & " is a CPU"
    return false
  if props.apiVersion < requiredApi:
    why = name & " has Vulkan " & $vkApiMajor(props.apiVersion) & "." & $vkApiMinor(props.apiVersion) & ", below 1.2"
    return false
  var f = default(Features)
  link(f)
  c.inst.getPhysicalDeviceFeatures2(phys, addr f.base)
  let lacks = missing(f, narrow)
  if lacks.len > 0:
    why = name & " lacks" & lacks
    return false
  var nanSafe = VkPhysicalDeviceFloatControlsProperties(sType: vkStructureTypePhysicalDeviceFloatControlsProperties)
  var props2 = VkPhysicalDeviceProperties2(sType: vkStructureTypePhysicalDeviceProperties2, pNext: addr nanSafe)
  c.inst.getPhysicalDeviceProperties2(phys, addr props2)
  if nanSafe.shaderSignedZeroInfNanPreserveFloat32 == 0'u32:
    why = name & " does not keep NaN, Inf and signed zeros on request (shaderSignedZeroInfNanPreserveFloat32)"
    return false
  var count = 0'u32
  c.inst.getPhysicalDeviceQueueFamilyProperties(phys, addr count, nil)
  if count > 0'u32:
    var families = newSeq[VkQueueFamilyProperties](int(count))
    c.inst.getPhysicalDeviceQueueFamilyProperties(phys, addr count, addr families[0])
    for i in 0 ..< int(count):
      if (families[i].queueFlags and vkQueueComputeBit) != 0'u32 and families[i].queueCount > 0'u32:
        c.family = uint32(i)
        return true
  why = name & " has no compute queue"

proc choose(c: var Core; narrow: bool): bool =
  ## A GPU of its own first, then any other; never a CPU that only plays one.
  var count = 0'u32
  if not good(c, "vkEnumeratePhysicalDevices", c.inst.enumeratePhysicalDevices(c.instance, addr count, nil), deviceFault):
    return false
  if count == 0'u32: return failed(c, deviceFault, "no physical device")
  var all = newSeq[pointer](int(count))
  if not good(c, "vkEnumeratePhysicalDevices", c.inst.enumeratePhysicalDevices(c.instance, addr count, addr all[0]), deviceFault):
    return false
  var reasons = ""
  for ownFirst in [true, false]:
    for i in 0 ..< int(count):
      var props = default(VkPhysicalDeviceProperties)
      c.inst.getPhysicalDeviceProperties(all[i], addr props)
      if (props.deviceType == discreteGpu) != ownFirst: continue
      var why = ""
      if suits(c, all[i], props, narrow, why):
        c.phys = all[i]
        c.name = textOf(props.deviceName)
        c.apiVersion = props.apiVersion
        c.maxWorkGroupCount = min(props.limits.maxComputeWorkGroupCount[0],
          min(props.limits.maxComputeWorkGroupCount[1], props.limits.maxComputeWorkGroupCount[2]))
        return true
      if reasons.len > 0: reasons.add "; "
      reasons.add why
  result = failed(c, deviceFault, "no device the kernels can run on: " & reasons)

proc chooseMemory(c: var Core): bool =
  ## Memory the host and the kernels both see: on the GPU first, else anywhere.
  var mem = default(VkPhysicalDeviceMemoryProperties)
  c.inst.getPhysicalDeviceMemoryProperties(c.phys, addr mem)
  let shared = vkMemoryPropertyHostVisible or vkMemoryPropertyHostCoherent
  for want in [shared or vkMemoryPropertyDeviceLocal, shared]:
    for i in 0 ..< int(mem.memoryTypeCount):
      if (mem.memoryTypes[i].propertyFlags and want) == want:
        c.memoryType = uint32(i)
        return true
  result = failed(c, deviceFault, c.name & " has no memory the host can see")

proc open*(c: var Core; narrow: bool): bool =
  ## The GPU to compute on. `narrow`: the kernels use integers of 8 and 16 bits.
  if not load(c): return false
  # A portability driver (MoltenVK behind a loader) is listed only when asked for.
  let portable = instanceHas(c, portabilityEnumeration)
  var asked: array[1, cstring] = [cstring(portabilityEnumeration)]
  var app = VkApplicationInfo(sType: vkStructureTypeApplicationInfo, pApplicationName: "nim-vulkan-compute",
                              pEngineName: "nim-compute", apiVersion: requiredApi)
  var ii = VkInstanceCreateInfo(sType: vkStructureTypeInstanceCreateInfo, pApplicationInfo: addr app)
  if portable:
    ii.flags = vkInstanceCreateEnumeratePortability
    ii.enabledExtensionCount = 1'u32
    ii.ppEnabledExtensionNames = cast[cstringArray](addr asked)   # no conversion exists; both are C's char**
  if not good(c, "vkCreateInstance", c.g.createInstance(addr ii, nil, addr c.instance), deviceFault): return false
  if not bindInstance(c) or not choose(c, narrow) or not chooseMemory(c): return false
  # One compute queue, the features the kernels use, and VK_KHR_portability_subset where the
  # driver lists it (the specification requires it to be enabled then).
  var want = default(Features)
  link(want)
  want.address.bufferDeviceAddress = 1'u32
  want.scalar.scalarBlockLayout = 1'u32
  want.base.features.shaderInt64 = 1'u32
  if narrow:
    want.storage8.storageBuffer8BitAccess = 1'u32
    want.storage16.storageBuffer16BitAccess = 1'u32
    want.int8.shaderInt8 = 1'u32
    want.base.features.shaderInt16 = 1'u32
  var subset: array[1, cstring] = [cstring(portabilitySubset)]
  var priority = 1.0'f32
  var qi = VkDeviceQueueCreateInfo(sType: vkStructureTypeDeviceQueueCreateInfo, queueFamilyIndex: c.family,
                                   queueCount: 1'u32, pQueuePriorities: addr priority)
  var di = VkDeviceCreateInfo(sType: vkStructureTypeDeviceCreateInfo, pNext: addr want.base,
                              queueCreateInfoCount: 1'u32, pQueueCreateInfos: addr qi)
  if deviceHas(c, portabilitySubset):
    di.enabledExtensionCount = 1'u32
    di.ppEnabledExtensionNames = cast[cstringArray](addr subset)  # as above
  if not good(c, "vkCreateDevice on " & c.name, c.inst.createDevice(c.phys, addr di, nil, addr c.device), deviceFault):
    return false
  if not bindDevice(c): return false
  c.d.getDeviceQueue(c.device, c.family, 0'u32, addr c.queue)
  var pool = VkCommandPoolCreateInfo(sType: vkStructureTypeCommandPoolCreateInfo,
                                     flags: vkCommandPoolResetCommandBuffer, queueFamilyIndex: c.family)
  if not good(c, "vkCreateCommandPool", c.d.createCommandPool(c.device, addr pool, nil, addr c.pool)): return false
  var cba = VkCommandBufferAllocateInfo(sType: vkStructureTypeCommandBufferAllocateInfo, commandPool: c.pool,
                                        commandBufferCount: 1'u32)
  if not good(c, "vkAllocateCommandBuffers", c.d.allocateCommandBuffers(c.device, addr cba, addr c.cmd)): return false
  var fi = VkFenceCreateInfo(sType: vkStructureTypeFenceCreateInfo)
  if not good(c, "vkCreateFence", c.d.createFence(c.device, addr fi, nil, addr c.fence)): return false
  var pushed = VkPushConstantRange(stageFlags: vkShaderStageCompute, offset: 0'u32, size: 8'u32)
  var li = VkPipelineLayoutCreateInfo(sType: vkStructureTypePipelineLayoutCreateInfo,
                                      pushConstantRangeCount: 1'u32, pPushConstantRanges: addr pushed)
  result = good(c, "vkCreatePipelineLayout", c.d.createPipelineLayout(c.device, addr li, nil, addr c.layout))

proc release*(c: Core; m: Memory) =
  ## The memory is unmapped by freeing it. No recorded work may still use it.
  c.d.destroyBuffer(c.device, m.buffer, nil)
  c.d.freeMemory(c.device, m.memory, nil)

proc allocate*(c: var Core; bytes: int; m: var Memory): bool =
  ## At least one byte, bound, mapped and addressed. Its content is not defined.
  var made = Memory(bytes: max(bytes, 1))
  var bi = VkBufferCreateInfo(sType: vkStructureTypeBufferCreateInfo, size: uint64(made.bytes),
    usage: vkBufferUsageStorageBuffer or vkBufferUsageShaderDeviceAddress or
           vkBufferUsageTransferSrc or vkBufferUsageTransferDst)
  if not good(c, "vkCreateBuffer", c.d.createBuffer(c.device, addr bi, nil, addr made.buffer)): return false
  var req = default(VkMemoryRequirements)
  c.d.getBufferMemoryRequirements(c.device, made.buffer, addr req)
  if (req.memoryTypeBits and (1'u32 shl c.memoryType)) == 0'u32:
    c.d.destroyBuffer(c.device, made.buffer, nil)
    return failed(c, callFault, "a buffer cannot live in memory type " & $c.memoryType)
  var flags = VkMemoryAllocateFlagsInfo(sType: vkStructureTypeMemoryAllocateFlagsInfo,
                                        flags: vkMemoryAllocateDeviceAddress)
  var ai = VkMemoryAllocateInfo(sType: vkStructureTypeMemoryAllocateInfo, pNext: addr flags,
                                allocationSize: req.size, memoryTypeIndex: c.memoryType)
  if not good(c, "allocating " & $bytes & " bytes", c.d.allocateMemory(c.device, addr ai, nil, addr made.memory), memoryFault):
    c.d.destroyBuffer(c.device, made.buffer, nil)
    return false
  if not good(c, "vkBindBufferMemory", c.d.bindBufferMemory(c.device, made.buffer, made.memory, 0'u64)) or
      not good(c, "vkMapMemory", c.d.mapMemory(c.device, made.memory, 0'u64, vkWholeSize, 0'u32, addr made.host)):
    release c, made
    return false
  var di = VkBufferDeviceAddressInfo(sType: vkStructureTypeBufferDeviceAddressInfo, buffer: made.buffer)
  made.address = c.d.getBufferDeviceAddress(c.device, addr di)
  m = made
  result = true

proc prepare*(c: var Core; spirv: seq[uint32]; p: var Pipeline): bool =
  ## A pipeline of a kernel whose entry point is `main`. Its float operations are not fused.
  ## Whoever takes kernels from elsewhere asks `rules.violation` first.
  if broken(spirv): return failed(c, kernelFault, "this is no SPIR-V")
  var words = noContraction(spirv)
  var made = Pipeline(module: 0'u64, pipeline: 0'u64)
  var si = VkShaderModuleCreateInfo(sType: vkStructureTypeShaderModuleCreateInfo,
                                    codeSize: csize_t(words.len * 4), pCode: addr words[0])
  if not good(c, "vkCreateShaderModule", c.d.createShaderModule(c.device, addr si, nil, addr made.module)): return false
  var ci = VkComputePipelineCreateInfo(sType: vkStructureTypeComputePipelineCreateInfo,
    stage: VkPipelineShaderStageCreateInfo(sType: vkStructureTypePipelineShaderStageCreateInfo,
                                           stage: int32(vkShaderStageCompute), module: made.module, pName: "main"),
    layout: c.layout, basePipelineIndex: -1'i32)
  if not good(c, "vkCreateComputePipelines", c.d.createComputePipelines(c.device, 0'u64, 1'u32, addr ci, nil, addr made.pipeline)):
    c.d.destroyShaderModule(c.device, made.module, nil)
    return false
  p = made
  result = true

proc forget*(c: Core; p: Pipeline) =
  ## No recorded work may still use it.
  c.d.destroyPipeline(c.device, p.pipeline, nil)
  c.d.destroyShaderModule(c.device, p.module, nil)

proc record*(c: var Core; p: Pipeline; args: uint64; x, y, z: uint32): bool =
  ## `x` * `y` * `z` workgroups, behind what is recorded already. `args`: the address of the
  ## argument block.
  if c.stuck: return failed(c, stuckFault, "the GPU did not finish earlier work")
  if not c.recording:
    var bi = VkCommandBufferBeginInfo(sType: vkStructureTypeCommandBufferBeginInfo, flags: vkCommandBufferOneTimeSubmit)
    if not good(c, "vkBeginCommandBuffer", c.d.beginCommandBuffer(c.cmd, addr bi)): return false
    c.recording = true
  var at = args
  c.d.cmdBindPipeline(c.cmd, vkPipelineBindPointCompute, p.pipeline)
  c.d.cmdPushConstants(c.cmd, c.layout, vkShaderStageCompute, 0'u32, 8'u32, addr at)
  c.d.cmdDispatch(c.cmd, x, y, z)
  # The next dispatch reads what this one wrote.
  var between = VkMemoryBarrier(sType: vkStructureTypeMemoryBarrier, srcAccessMask: vkAccessShaderWrite,
                                dstAccessMask: vkAccessShaderRead or vkAccessShaderWrite)
  c.d.cmdPipelineBarrier(c.cmd, vkPipelineStageComputeShader, vkPipelineStageComputeShader, 0'u32, 1'u32, addr between,
                         0'u32, nil, 0'u32, nil)
  result = true

proc finish*(c: var Core; patienceNs = high(uint64)): bool =
  ## The recorded work run to its end, its writes visible to the host. Work that takes longer
  ## than `patienceNs` leaves the GPU `stuckFault` for good.
  if c.stuck: return failed(c, stuckFault, "the GPU did not finish earlier work")
  if not c.recording: return true
  var toHost = VkMemoryBarrier(sType: vkStructureTypeMemoryBarrier, srcAccessMask: vkAccessShaderWrite,
                               dstAccessMask: vkAccessHostRead)
  c.d.cmdPipelineBarrier(c.cmd, vkPipelineStageComputeShader, vkPipelineStageHost, 0'u32, 1'u32, addr toHost,
                         0'u32, nil, 0'u32, nil)
  c.recording = false
  if not good(c, "vkEndCommandBuffer", c.d.endCommandBuffer(c.cmd)): return false
  var submit = VkSubmitInfo(sType: vkStructureTypeSubmitInfo, commandBufferCount: 1'u32, pCommandBuffers: addr c.cmd)
  if not good(c, "vkQueueSubmit", c.d.queueSubmit(c.queue, 1'u32, addr submit, c.fence)): return false
  let done = c.d.waitForFences(c.device, 1'u32, addr c.fence, 1'u32, patienceNs)
  if done != vkSuccess:
    c.stuck = true
    return failed(c, stuckFault, "the GPU did not finish (VkResult " & $done & ")")
  if not good(c, "vkResetFences", c.d.resetFences(c.device, 1'u32, addr c.fence)): return false
  result = good(c, "vkResetCommandBuffer", c.d.resetCommandBuffer(c.cmd, 0'u32))
