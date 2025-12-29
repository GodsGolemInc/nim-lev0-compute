## Level Zero Module Management
##
## High-level API for Level Zero module (SPIR-V) operations.

import ffi/types
import ffi/level_zero
import errors
import context
import device

type
  L0ModuleFormat* = enum
    lmfSPIRV   ## SPIR-V intermediate language
    lmfNative  ## Pre-compiled native binary

  L0ModuleBuildLog* = ref object
    handle*: ze_module_build_log_handle_t

  L0Module* = ref object
    context*: L0Context
    device*: L0Device
    handle*: ze_module_handle_t
    format*: L0ModuleFormat
    buildLog*: L0ModuleBuildLog

proc getBuildLogString*(log: L0ModuleBuildLog): string =
  ## Get the build log as a string.
  if log == nil or log.handle == ze_module_build_log_handle_t(nil):
    return ""

  var size: csize_t
  let sizeRes = zeModuleBuildLogGetString(log.handle, addr size, nil)
  if sizeRes != ZE_RESULT_SUCCESS or size == 0:
    return ""

  result = newString(size.int - 1)
  discard zeModuleBuildLogGetString(log.handle, addr size, result.cstring)

proc destroy*(log: L0ModuleBuildLog) =
  ## Destroy a module build log.
  if log != nil and log.handle != ze_module_build_log_handle_t(nil):
    discard zeModuleBuildLogDestroy(log.handle)

proc createModule*(ctx: L0Context, device: L0Device, spirvCode: openArray[byte],
                   buildFlags: string = ""): NlzResult[L0Module] =
  ## Create a module from SPIR-V code.
  if spirvCode.len == 0:
    return err[L0Module](ekModuleCreationFailed, "Empty SPIR-V code")

  # Create module descriptor
  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_MODULE_DESC

  var moduleHandle: ze_module_handle_t
  var buildLogHandle: ze_module_build_log_handle_t

  let res = zeModuleCreate(ctx.handle, device.handle, addr desc,
                           addr moduleHandle, addr buildLogHandle)

  var buildLog: L0ModuleBuildLog = nil
  if buildLogHandle != ze_module_build_log_handle_t(nil):
    buildLog = L0ModuleBuildLog(handle: buildLogHandle)

  if res != ZE_RESULT_SUCCESS:
    let logStr = if buildLog != nil: buildLog.getBuildLogString() else: ""
    if buildLog != nil:
      buildLog.destroy()
    return err[L0Module](ekModuleBuildFailure, "zeModuleCreate failed: " & logStr, zeResult = res)

  ok(L0Module(
    context: ctx,
    device: device,
    handle: moduleHandle,
    format: lmfSPIRV,
    buildLog: buildLog
  ))

proc createModuleNative*(ctx: L0Context, device: L0Device,
                         nativeCode: openArray[byte]): NlzResult[L0Module] =
  ## Create a module from native pre-compiled code.
  if nativeCode.len == 0:
    return err[L0Module](ekModuleCreationFailed, "Empty native code")

  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_MODULE_DESC

  var moduleHandle: ze_module_handle_t
  var buildLogHandle: ze_module_build_log_handle_t

  let res = zeModuleCreate(ctx.handle, device.handle, addr desc,
                           addr moduleHandle, addr buildLogHandle)

  if res != ZE_RESULT_SUCCESS:
    if buildLogHandle != ze_module_build_log_handle_t(nil):
      discard zeModuleBuildLogDestroy(buildLogHandle)
    return err[L0Module](ekModuleCreationFailed, "zeModuleCreate failed", zeResult = res)

  var buildLog: L0ModuleBuildLog = nil
  if buildLogHandle != ze_module_build_log_handle_t(nil):
    buildLog = L0ModuleBuildLog(handle: buildLogHandle)

  ok(L0Module(
    context: ctx,
    device: device,
    handle: moduleHandle,
    format: lmfNative,
    buildLog: buildLog
  ))

proc destroy*(module: L0Module) =
  ## Destroy a Level Zero module.
  if module.buildLog != nil:
    module.buildLog.destroy()
  if module.handle != ZE_MODULE_NULL:
    discard zeModuleDestroy(module.handle)

proc `$`*(module: L0Module): string =
  "L0Module(format=" & $module.format & ")"
