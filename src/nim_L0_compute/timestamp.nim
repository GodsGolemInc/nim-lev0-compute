## Level Zero Kernel Timestamp Queries
##
## High-level API for querying kernel execution timestamps.
## Requires event pools created with epfKernelTimestamp flag.

import ffi/types
import ffi/level_zero
import errors
import event
import device

type
  L0KernelTimestamp* = object
    ## Kernel timestamp result containing global and context timestamps.
    globalStart*: uint64       ## Global start timestamp
    globalEnd*: uint64         ## Global end timestamp
    contextStart*: uint64      ## Context start timestamp
    contextEnd*: uint64        ## Context end timestamp

  L0TimestampInfo* = object
    ## Device timestamp properties.
    timerResolution*: uint64       ## Timer resolution in nanoseconds
    timestampValidBits*: uint32    ## Valid bits in timestamp value
    kernelTimestampValidBits*: uint32  ## Valid bits for kernel timestamps

proc queryKernelTimestamp*(event: L0Event): NlzResult[L0KernelTimestamp] =
  ## Query kernel execution timestamps from an event.
  ## The event must belong to a pool created with epfKernelTimestamp flag.
  ## The event must be in signaled state.
  var result: ze_kernel_timestamp_result_t
  let res = zeEventQueryKernelTimestamp(event.handle, addr result)
  if res != ZE_RESULT_SUCCESS:
    return err[L0KernelTimestamp](ekTimestampQueryFailed,
      "zeEventQueryKernelTimestamp failed", zeResult = res)

  ok(L0KernelTimestamp(
    globalStart: result.global.kernelStart,
    globalEnd: result.global.kernelEnd,
    contextStart: result.context.kernelStart,
    contextEnd: result.context.kernelEnd
  ))

proc getTimestampInfo*(device: L0Device): L0TimestampInfo =
  ## Get timestamp properties from device info.
  L0TimestampInfo(
    timerResolution: device.info.timerResolution,
    timestampValidBits: device.info.timestampValidBits,
    kernelTimestampValidBits: device.info.kernelTimestampValidBits
  )

proc globalDuration*(ts: L0KernelTimestamp): uint64 =
  ## Calculate duration using global timestamps (in device timer ticks).
  ts.globalEnd - ts.globalStart

proc contextDuration*(ts: L0KernelTimestamp): uint64 =
  ## Calculate duration using context timestamps (in device timer ticks).
  ts.contextEnd - ts.contextStart

proc globalDurationNs*(ts: L0KernelTimestamp, timerResolution: uint64): float64 =
  ## Calculate duration in nanoseconds using global timestamps.
  ## timerResolution is from device properties (in nanoseconds per tick).
  float64(ts.globalDuration) * float64(timerResolution)

proc contextDurationNs*(ts: L0KernelTimestamp, timerResolution: uint64): float64 =
  ## Calculate duration in nanoseconds using context timestamps.
  ## timerResolution is from device properties (in nanoseconds per tick).
  float64(ts.contextDuration) * float64(timerResolution)

proc globalDurationMs*(ts: L0KernelTimestamp, timerResolution: uint64): float64 =
  ## Calculate duration in milliseconds using global timestamps.
  ts.globalDurationNs(timerResolution) / 1_000_000.0

proc contextDurationMs*(ts: L0KernelTimestamp, timerResolution: uint64): float64 =
  ## Calculate duration in milliseconds using context timestamps.
  ts.contextDurationNs(timerResolution) / 1_000_000.0

proc maskTimestamp*(value: uint64, validBits: uint32): uint64 =
  ## Mask a timestamp value to its valid bits.
  if validBits >= 64:
    value
  else:
    value and ((1'u64 shl validBits) - 1)

proc newTimestampEventPool*(ctx: L0Context, count: uint32,
                            hostVisible: bool = true): NlzResult[L0EventPool] =
  ## Create an event pool with kernel timestamp support.
  ## This is a convenience wrapper around newL0EventPool.
  var flags: set[L0EventPoolFlag] = {epfKernelTimestamp}
  if hostVisible:
    flags.incl(epfHostVisible)
  newL0EventPool(ctx, count, flags)

proc `$`*(ts: L0KernelTimestamp): string =
  "L0KernelTimestamp(global=" & $ts.globalStart & "->" & $ts.globalEnd &
    ", context=" & $ts.contextStart & "->" & $ts.contextEnd & ")"

proc `$`*(info: L0TimestampInfo): string =
  "L0TimestampInfo(resolution=" & $info.timerResolution & "ns" &
    ", validBits=" & $info.timestampValidBits &
    ", kernelBits=" & $info.kernelTimestampValidBits & ")"
