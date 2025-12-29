## Level Zero Event Management
##
## High-level API for Level Zero event pool and event operations.

import ffi/types
import ffi/level_zero
import errors
import context
import device

type
  L0EventPoolFlag* = enum
    epfHostVisible = 0x01   ## Events visible to host
    epfIpc = 0x02           ## Events usable for IPC
    epfKernelTimestamp = 0x04  ## Kernel timestamps

  L0EventScopeFlag* = enum
    esfSubDevice = 0x01     ## Subdevice scope
    esfDevice = 0x02        ## Device scope
    esfHost = 0x04          ## Host scope

  L0EventStatus* = enum
    esSignaled              ## Event is signaled
    esNotSignaled           ## Event is not signaled
    esNotReady              ## Event not ready

  L0EventPool* = ref object
    handle*: ze_event_pool_handle_t
    context*: L0Context
    count*: uint32          ## Number of events in pool
    flags*: uint32

  L0Event* = ref object
    handle*: ze_event_handle_t
    pool*: L0EventPool
    index*: uint32

  L0EventPoolDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    flags: uint32
    count: uint32

  L0EventDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    index: uint32
    signal: uint32
    wait: uint32

proc newL0EventPool*(ctx: L0Context, count: uint32,
                     flags: set[L0EventPoolFlag] = {}): NlzResult[L0EventPool] =
  ## Create a new event pool.
  if count == 0:
    return err[L0EventPool](ekInvalidSize, "Event pool count must be > 0")

  var flagBits: uint32 = 0
  if epfHostVisible in flags: flagBits = flagBits or 0x01
  if epfIpc in flags: flagBits = flagBits or 0x02
  if epfKernelTimestamp in flags: flagBits = flagBits or 0x04

  var desc = L0EventPoolDesc(
    stype: ZE_STRUCTURE_TYPE_EVENT_POOL_DESC,
    pNext: nil,
    flags: flagBits,
    count: count
  )

  var pool: ze_event_pool_handle_t
  let res = zeEventPoolCreate(ctx.handle, cast[ptr ze_base_desc_t](addr desc),
                              0, nil, addr pool)
  if res != ZE_RESULT_SUCCESS:
    return err[L0EventPool](ekEventPoolCreationFailed,
      "zeEventPoolCreate failed", zeResult = res)

  ok(L0EventPool(
    handle: pool,
    context: ctx,
    count: count,
    flags: flagBits
  ))

proc newL0EventPoolWithDevices*(ctx: L0Context, devices: seq[L0Device],
                                count: uint32,
                                flags: set[L0EventPoolFlag] = {}): NlzResult[L0EventPool] =
  ## Create a new event pool associated with specific devices.
  if count == 0:
    return err[L0EventPool](ekInvalidSize, "Event pool count must be > 0")
  if devices.len == 0:
    return err[L0EventPool](ekInvalidArgument, "At least one device required")

  var flagBits: uint32 = 0
  if epfHostVisible in flags: flagBits = flagBits or 0x01
  if epfIpc in flags: flagBits = flagBits or 0x02
  if epfKernelTimestamp in flags: flagBits = flagBits or 0x04

  var desc = L0EventPoolDesc(
    stype: ZE_STRUCTURE_TYPE_EVENT_POOL_DESC,
    pNext: nil,
    flags: flagBits,
    count: count
  )

  var deviceHandles = newSeq[ze_device_handle_t](devices.len)
  for i, dev in devices:
    deviceHandles[i] = dev.handle

  var pool: ze_event_pool_handle_t
  let res = zeEventPoolCreate(ctx.handle, cast[ptr ze_base_desc_t](addr desc),
                              devices.len.uint32, addr deviceHandles[0], addr pool)
  if res != ZE_RESULT_SUCCESS:
    return err[L0EventPool](ekEventPoolCreationFailed,
      "zeEventPoolCreate failed", zeResult = res)

  ok(L0EventPool(
    handle: pool,
    context: ctx,
    count: count,
    flags: flagBits
  ))

proc destroy*(pool: L0EventPool): NlzResult[void] =
  ## Destroy an event pool.
  if pool.handle == ZE_EVENT_POOL_NULL:
    return ok()
  let res = zeEventPoolDestroy(pool.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekEventPoolOperationFailed,
      "zeEventPoolDestroy failed", zeResult = res)
  pool.handle = ZE_EVENT_POOL_NULL
  ok()

proc isValid*(pool: L0EventPool): bool =
  ## Check if event pool is valid.
  pool.handle != ZE_EVENT_POOL_NULL

proc newL0Event*(pool: L0EventPool, index: uint32,
                 signalScope: set[L0EventScopeFlag] = {esfHost},
                 waitScope: set[L0EventScopeFlag] = {esfHost}): NlzResult[L0Event] =
  ## Create a new event from pool.
  if index >= pool.count:
    return err[L0Event](ekInvalidArgument,
      "Event index " & $index & " exceeds pool count " & $pool.count)

  var signalBits: uint32 = 0
  if esfSubDevice in signalScope: signalBits = signalBits or 0x01
  if esfDevice in signalScope: signalBits = signalBits or 0x02
  if esfHost in signalScope: signalBits = signalBits or 0x04

  var waitBits: uint32 = 0
  if esfSubDevice in waitScope: waitBits = waitBits or 0x01
  if esfDevice in waitScope: waitBits = waitBits or 0x02
  if esfHost in waitScope: waitBits = waitBits or 0x04

  var desc = L0EventDesc(
    stype: ZE_STRUCTURE_TYPE_EVENT_DESC,
    pNext: nil,
    index: index,
    signal: signalBits,
    wait: waitBits
  )

  var event: ze_event_handle_t
  let res = zeEventCreate(pool.handle, cast[ptr ze_base_desc_t](addr desc), addr event)
  if res != ZE_RESULT_SUCCESS:
    return err[L0Event](ekEventCreationFailed,
      "zeEventCreate failed", zeResult = res)

  ok(L0Event(
    handle: event,
    pool: pool,
    index: index
  ))

proc destroy*(event: L0Event): NlzResult[void] =
  ## Destroy an event.
  if event.handle == ZE_EVENT_NULL:
    return ok()
  let res = zeEventDestroy(event.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekEventOperationFailed,
      "zeEventDestroy failed", zeResult = res)
  event.handle = ZE_EVENT_NULL
  ok()

proc isValid*(event: L0Event): bool =
  ## Check if event is valid.
  event.handle != ZE_EVENT_NULL

proc hostSignal*(event: L0Event): NlzResult[void] =
  ## Signal the event from the host.
  let res = zeEventHostSignal(event.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekEventOperationFailed,
      "zeEventHostSignal failed", zeResult = res)
  ok()

proc hostReset*(event: L0Event): NlzResult[void] =
  ## Reset the event from the host.
  let res = zeEventHostReset(event.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekEventOperationFailed,
      "zeEventHostReset failed", zeResult = res)
  ok()

proc queryStatus*(event: L0Event): L0EventStatus =
  ## Query the status of an event (non-blocking).
  let res = zeEventQueryStatus(event.handle)
  case res
  of ZE_RESULT_SUCCESS: esSignaled
  of ZE_RESULT_NOT_READY: esNotReady
  else: esNotSignaled

proc isSignaled*(event: L0Event): bool =
  ## Check if event is signaled.
  event.queryStatus() == esSignaled

proc hostSynchronize*(event: L0Event, timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Wait for the event to be signaled (blocking).
  let res = zeEventHostSynchronize(event.handle, timeout)
  if res == ZE_RESULT_NOT_READY:
    return err[void](ekNotReady, "Event not signaled within timeout", zeResult = res)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekEventOperationFailed,
      "zeEventHostSynchronize failed", zeResult = res)
  ok()

proc wait*(event: L0Event, timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Alias for hostSynchronize.
  event.hostSynchronize(timeout)

proc `$`*(pool: L0EventPool): string =
  "L0EventPool(count=" & $pool.count & ", flags=0x" & $pool.flags.toHex(2) & ")"

proc `$`*(event: L0Event): string =
  "L0Event(index=" & $event.index & ", signaled=" & $event.isSignaled() & ")"

proc `$`*(status: L0EventStatus): string =
  case status
  of esSignaled: "signaled"
  of esNotSignaled: "not signaled"
  of esNotReady: "not ready"
