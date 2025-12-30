## Level Zero Compute Error Handling

import ffi/types

type
  NlzErrorKind* = enum
    ekNotInitialized = "Level Zero not initialized"
    ekUnavailable = "Level Zero unavailable"
    ekDeviceLost = "Device lost"
    ekInvalidDevice = "Invalid device"
    ekOutOfDeviceMemory = "Out of device memory"
    ekOutOfHostMemory = "Out of host memory"
    ekModuleBuildFailure = "Module build failure"
    ekInvalidNativeBinary = "Invalid native binary"
    ekInvalidSPIRV = "Invalid SPIR-V"
    ekNotReady = "Not ready"
    ekTimeout = "Timeout"
    ekInvalidArgument = "Invalid argument"
    ekInvalidEnumeration = "Invalid enumeration"
    ekUnsupportedVersion = "Unsupported version"
    ekContextCreationFailed = "Context creation failed"
    ekMemoryAllocationFailed = "Memory allocation failed"
    ekMemoryOperationFailed = "Memory operation failed"
    ekInvalidSize = "Invalid size"

    # Module/Kernel errors
    ekModuleCreationFailed = "Module creation failed"
    ekKernelCreationFailed = "Kernel creation failed"
    ekKernelOperationFailed = "Kernel operation failed"
    ekInvalidKernelName = "Invalid kernel name"

    # Command queue/list errors
    ekCommandQueueCreationFailed = "Command queue creation failed"
    ekCommandQueueOperationFailed = "Command queue operation failed"
    ekCommandListCreationFailed = "Command list creation failed"
    ekCommandListOperationFailed = "Command list operation failed"

    # Event/Fence errors
    ekEventPoolCreationFailed = "Event pool creation failed"
    ekEventPoolOperationFailed = "Event pool operation failed"
    ekEventCreationFailed = "Event creation failed"
    ekEventOperationFailed = "Event operation failed"
    ekFenceCreationFailed = "Fence creation failed"
    ekFenceOperationFailed = "Fence operation failed"

    # Timestamp errors
    ekTimestampQueryFailed = "Timestamp query failed"

    # Unified Shared Memory errors
    ekMemoryQueryFailed = "Memory query failed"
    ekMemoryAdviceFailed = "Memory advice operation failed"
    ekPrefetchFailed = "Memory prefetch failed"
    ekResidencyFailed = "Memory residency operation failed"
    ekInvalidPointer = "Invalid memory pointer"

    ekUnknown = "Unknown Level Zero error"

  NlzError* = object
    kind*: NlzErrorKind
    message*: string
    zeResult*: ze_result_t

  NlzResult*[T] = object
    case isOk*: bool
    of true:
      value*: T
    of false:
      error*: NlzError

proc ok*[T](value: T): NlzResult[T] =
  NlzResult[T](isOk: true, value: value)

proc ok*(): NlzResult[void] =
  NlzResult[void](isOk: true)

proc err*[T](kind: NlzErrorKind, message: string = "",
             zeResult: ze_result_t = ZE_RESULT_SUCCESS): NlzResult[T] =
  let msg = if message.len > 0: message else: $kind
  NlzResult[T](isOk: false, error: NlzError(kind: kind, message: msg, zeResult: zeResult))

proc err*[T](e: NlzError): NlzResult[T] =
  NlzResult[T](isOk: false, error: e)

proc isErr*[T](r: NlzResult[T]): bool = not r.isOk

proc get*[T](r: NlzResult[T]): T =
  if r.isOk: r.value
  else: raise newException(ValueError, "NlzResult error: " & r.error.message)

proc getOr*[T](r: NlzResult[T], default: T): T =
  if r.isOk: r.value else: default

proc map*[T, U](r: NlzResult[T], f: proc(v: T): U): NlzResult[U] =
  if r.isOk: ok(f(r.value)) else: err[U](r.error)

proc flatMap*[T, U](r: NlzResult[T], f: proc(v: T): NlzResult[U]): NlzResult[U] =
  if r.isOk: f(r.value) else: err[U](r.error)

proc zeResultToNlz*(zr: ze_result_t): NlzResult[void] =
  case zr
  of ZE_RESULT_SUCCESS: ok()
  of ZE_RESULT_NOT_READY: err[void](ekNotReady, zeResult = zr)
  of ZE_RESULT_ERROR_UNINITIALIZED: err[void](ekNotInitialized, zeResult = zr)
  of ZE_RESULT_ERROR_DEVICE_LOST: err[void](ekDeviceLost, zeResult = zr)
  of ZE_RESULT_ERROR_OUT_OF_HOST_MEMORY: err[void](ekOutOfHostMemory, zeResult = zr)
  of ZE_RESULT_ERROR_OUT_OF_DEVICE_MEMORY: err[void](ekOutOfDeviceMemory, zeResult = zr)
  of ZE_RESULT_ERROR_MODULE_BUILD_FAILURE: err[void](ekModuleBuildFailure, zeResult = zr)
  of ZE_RESULT_ERROR_INVALID_NATIVE_BINARY: err[void](ekInvalidNativeBinary, zeResult = zr)
  of ZE_RESULT_ERROR_INVALID_NULL_HANDLE, ZE_RESULT_ERROR_INVALID_NULL_POINTER:
    err[void](ekInvalidArgument, zeResult = zr)
  of ZE_RESULT_ERROR_INVALID_ENUMERATION, ZE_RESULT_ERROR_UNSUPPORTED_ENUMERATION:
    err[void](ekInvalidEnumeration, zeResult = zr)
  else: err[void](ekUnknown, "Level Zero error: " & $zr, zr)

proc zeResultToNlz*[T](zr: ze_result_t, value: T): NlzResult[T] =
  if zr == ZE_RESULT_SUCCESS: ok(value)
  else: err[T](zeResultToNlz(zr).error)

template checkZe*(call: ze_result_t): NlzResult[void] =
  zeResultToNlz(call)

proc `$`*(e: NlzError): string =
  result = $e.kind
  if e.message.len > 0 and e.message != $e.kind:
    result &= ": " & e.message
  if e.zeResult != ZE_RESULT_SUCCESS:
    result &= " [" & $e.zeResult & "]"

proc `$`*[T](r: NlzResult[T]): string =
  if r.isOk:
    when T is void: "Ok()" else: "Ok(" & $r.value & ")"
  else: "Err(" & $r.error & ")"
