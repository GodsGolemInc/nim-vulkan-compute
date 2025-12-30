# Package

version       = "0.0.10"
author        = "jasagiri"
description   = "Vulkan compute backend for Nim ML framework (SPIR-V)"
license       = "Apache-2.0"
srcDir        = "src"

# Dependencies

requires "nim >= 2.0.0"

# Tasks

task test, "Run all tests":
  exec "nim c -r tests/test_all.nim"

task docs, "Generate documentation":
  exec "nim doc --project --index:on --outdir:docs/api src/nim_vulkan_compute.nim"
