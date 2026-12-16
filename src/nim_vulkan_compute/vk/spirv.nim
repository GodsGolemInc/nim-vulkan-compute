## The kernels, compiled from GLSL to SPIR-V when the package is built. Android has no shader
## compiler at run time, so the SPIR-V is made here, by
## glslc, and kept in the program as words; the machine that builds needs glslc, the one that
## runs does not.
##
## glslc is `-d:glslc=<path>`, else the Android NDK's (`$ANDROID_NDK_HOME`, or Homebrew's NDK),
## else the one on PATH. A build that finds none stops with the places it looked.
##
## nim-compute's CT-7 says no a*b + c is fused unless the source asks for it by name.
## GLSL has no switch for this, so every float add, subtract, multiply and divide of the
## compiled module is decorated NoContraction here, the way `--fmad=false` does it for
## NVRTC. `fma()` is an instruction of its own (GLSL.std.450 Fma) and stays fused.

import std/[os, strutils, macros]

const glslc {.strdefine.} = ""

proc findGlslc(): string {.compileTime.} =
  if glslc.len > 0: return glslc
  var tried: seq[string]
  for ndk in [getEnv("ANDROID_NDK_HOME"), getEnv("ANDROID_NDK_ROOT"), "/opt/homebrew/share/android-ndk"]:
    if ndk.len == 0: continue
    for host in ["darwin-x86_64", "linux-x86_64", "windows-x86_64"]:
      let candidate = ndk / "shader-tools" / host / "glslc"
      tried.add candidate
      if fileExists(candidate): return candidate
  let onPath = staticExec("command -v glslc").strip
  if onPath.len > 0: return onPath
  tried.add "glslc on PATH"
  error("nim-vulkan-compute: no glslc to compile the kernels; tried " & tried.join(", ") &
        ". Pass -d:glslc=<path>.")

const
  opDecorate = 71'u32
  decorationNoContraction = 42'u32
  contractible = [129'u32, 131, 133, 136]   ## OpFAdd, OpFSub, OpFMul, OpFDiv
  # The sections before the annotations (SPIR-V 2.4): capabilities, extensions, imports,
  # memory model, entry points, execution modes, debug names and sources.
  beforeAnnotations = [17'u32, 10, 11, 14, 15, 16, 331, 7, 3, 2, 4, 5, 6, 330, 8]

proc noContraction*(words: seq[uint32]): seq[uint32] {.compileTime.} =
  ## `words` with an `OpDecorate <id> NoContraction` for every result of a contractible
  ## operation, placed where the annotations begin.
  doAssert words.len > 5 and words[0] == 0x07230203'u32, "not a SPIR-V module"
  var ids: seq[uint32]
  var insertAt = -1
  var i = 5
  while i < words.len:
    let count = int(words[i] shr 16)
    let op = words[i] and 0xFFFF'u32
    doAssert count > 0 and i + count <= words.len, "a SPIR-V instruction runs past the module"
    if insertAt < 0 and op notin beforeAnnotations: insertAt = i
    if op in contractible: ids.add words[i + 2]
    i += count
  doAssert insertAt > 0
  result = words[0 ..< insertAt]
  for id in ids:
    result.add [(3'u32 shl 16) or opDecorate, id, decorationNoContraction]
  result.add words[insertAt .. ^1]

proc commandsRun(): bool {.compileTime.} =
  ## False under `nim check`, where the compiler runs no command and every gorgeEx gives ""
  ## (Nim's compiler/vmops: cmdCheck). Checking needs no SPIR-V.
  gorgeEx("echo vkc").output.strip == "vkc"

proc compileKernel*(source, defines: string): seq[uint32] {.compileTime.} =
  ## `source` compiled for Vulkan 1.2 with `defines` (`-DNAME=VALUE ...`), as SPIR-V words.
  ## Under `nim check` nothing is compiled and the words are empty.
  if not commandsRun(): return
  let cmd = quoteShell(findGlslc()) & " --target-env=vulkan1.2 -O -fshader-stage=compute -mfmt=num " &
            defines & " - -o -"
  let (output, code) = gorgeEx(cmd, source, cache = "vkc-1")
  if code != 0:
    error("nim-vulkan-compute: glslc failed (" & defines & "):\n" & output)
  var words: seq[uint32]
  for token in output.split({',', ' ', '\n', '\r', '\t'}):
    if token.len > 0:
      words.add uint32(parseHexInt(token))
  if words.len <= 5 or words[0] != 0x07230203'u32:
    error("nim-vulkan-compute: glslc gave no SPIR-V module (" & defines & "):\n" & output)
  noContraction(words)
