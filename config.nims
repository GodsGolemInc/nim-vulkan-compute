# 開発の作業 (`nim <task>`)。一覧は `nim help` の末尾。
#
#   nim test          tests/test_all.nim と tests/external/test_*.nim をこの機械で (Vulkan の装置が
#                     無ければ VKC-03 と型の試験だけが走り、残りは skip)
#   nim testAndroid   tests/external/test_*.nim (nim-compute の適合試験 test_vkc01_*.nim を含む) を
#                     adb の先の Android で。
#                     NDK は $ANDROID_NDK_HOME、無ければ Homebrew の android-ndk。端末が 2 台以上なら
#                     $ANDROID_SERIAL で選ぶ。
#
# nimble の task にしないのは、依存の解決が走るため (nim-compute の config.nims と同じ)。

import std/[os, strutils, algorithm]

const remoteDir = "/data/local/tmp/nim-vulkan-compute"

proc externalTests(): seq[string] =
  for f in listFiles("tests/external"):
    let name = f.extractFilename
    if name.startsWith("test_") and name.endsWith(".nim"): result.add f
  result.sort()

proc ndkClang(): string =
  ## The NDK's clang for 64-bit ARM Android 35 (Android 15), which the binaries need at least.
  var roots: seq[string]
  for v in ["ANDROID_NDK_HOME", "ANDROID_NDK_ROOT"]:
    if existsEnv(v): roots.add getEnv(v)
  roots.add "/opt/homebrew/share/android-ndk"
  for root in roots:
    for host in ["darwin-x86_64", "linux-x86_64"]:
      let clang = root / "toolchains/llvm/prebuilt" / host / "bin/aarch64-linux-android35-clang"
      if fileExists(clang): return clang
  quit "testAndroid: no NDK clang under " & roots.join(", ") & "; set ANDROID_NDK_HOME", 1

task test, "tests/test_all.nim and tests/external/test_*.nim on this machine":
  exec "nim c -r --hints:off tests/test_all.nim"
  for t in externalTests():
    echo "== " & t
    exec "nim c -r --hints:off " & t

proc runOnAndroid(clang, t: string) =
  let name = t.extractFilename.changeFileExt("")
  echo "== " & t & " (android)"
  exec "nim c --hints:off --os:android --cpu:arm64 --cc:clang --clang.exe:" & clang &
    " --clang.linkerexe:" & clang & " -o:bin/android/" & name & " " & t
  exec "adb push -q bin/android/" & name & " " & remoteDir & "/" & name
  # adb shell returns the test's exit code (adb 1.0.32 and later).
  exec "adb shell 'cd " & remoteDir & " && ./" & name & "'"

task testAndroid, "tests/external/test_*.nim on the Android device adb reaches":
  let clang = ndkClang()
  # The binaries go where this task pushes them from (-o: the task reads them back).
  mkDir("bin/android")
  exec "adb shell mkdir -p " & remoteDir
  for t in externalTests(): runOnAndroid(clang, t)
