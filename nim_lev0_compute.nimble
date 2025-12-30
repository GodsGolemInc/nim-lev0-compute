# Package

version       = "0.0.10"
author        = "jasagiri"
description   = "Intel Level Zero compute backend for Nim ML framework"
license       = "Apache-2.0"
srcDir        = "src"

# Dependencies

requires "nim >= 2.0.0"

# Tasks

task test, "Run all tests":
  exec "nim c -r tests/test_all.nim"

task docs, "Generate documentation":
  exec "nim doc --project --index:on --outdir:docs/api src/nim_lev0_compute.nim"
