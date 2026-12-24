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
import ./rules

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
