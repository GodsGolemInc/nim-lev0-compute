## Level Zero Fence Management
##
## High-level API for Level Zero fence synchronization.

import ffi/types
import ffi/level_zero
import errors
import command_queue

type
  L0FenceFlag* = enum
    ffSignaled = 0x01       ## Create fence in signaled state

  L0FenceStatus* = enum
    fsSignaled              ## Fence is signaled
    fsNotSignaled           ## Fence is not signaled
    fsNotReady              ## Fence not ready

  L0Fence* = ref object
    handle*: ze_fence_handle_t
    queue*: L0CommandQueue
    flags*: uint32

  L0FenceDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    flags: uint32

proc newL0Fence*(queue: L0CommandQueue,
                 flags: set[L0FenceFlag] = {}): NlzResult[L0Fence] =
  ## Create a new fence for a command queue.
  var flagBits: uint32 = 0
  if ffSignaled in flags: flagBits = flagBits or 0x01

  var desc = L0FenceDesc(
    stype: ZE_STRUCTURE_TYPE_FENCE_DESC,
    pNext: nil,
    flags: flagBits
  )

  var fence: ze_fence_handle_t
  let res = zeFenceCreate(queue.handle, cast[ptr ze_base_desc_t](addr desc), addr fence)
  if res != ZE_RESULT_SUCCESS:
    return err[L0Fence](ekFenceCreationFailed,
      "zeFenceCreate failed", zeResult = res)

  ok(L0Fence(
    handle: fence,
    queue: queue,
    flags: flagBits
  ))

proc destroy*(fence: L0Fence): NlzResult[void] =
  ## Destroy a fence.
  if fence.handle == ZE_FENCE_NULL:
    return ok()
  let res = zeFenceDestroy(fence.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekFenceOperationFailed,
      "zeFenceDestroy failed", zeResult = res)
  fence.handle = ZE_FENCE_NULL
  ok()

proc isValid*(fence: L0Fence): bool =
  ## Check if fence is valid.
  fence.handle != ZE_FENCE_NULL

proc queryStatus*(fence: L0Fence): L0FenceStatus =
  ## Query the status of a fence (non-blocking).
  let res = zeFenceQueryStatus(fence.handle)
  case res
  of ZE_RESULT_SUCCESS: fsSignaled
  of ZE_RESULT_NOT_READY: fsNotReady
  else: fsNotSignaled

proc isSignaled*(fence: L0Fence): bool =
  ## Check if fence is signaled.
  fence.queryStatus() == fsSignaled

proc hostSynchronize*(fence: L0Fence, timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Wait for the fence to be signaled (blocking).
  let res = zeFenceHostSynchronize(fence.handle, timeout)
  if res == ZE_RESULT_NOT_READY:
    return err[void](ekNotReady, "Fence not signaled within timeout", zeResult = res)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekFenceOperationFailed,
      "zeFenceHostSynchronize failed", zeResult = res)
  ok()

proc wait*(fence: L0Fence, timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Alias for hostSynchronize.
  fence.hostSynchronize(timeout)

proc reset*(fence: L0Fence): NlzResult[void] =
  ## Reset a fence to unsignaled state.
  let res = zeFenceReset(fence.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekFenceOperationFailed,
      "zeFenceReset failed", zeResult = res)
  ok()

proc `$`*(fence: L0Fence): string =
  "L0Fence(signaled=" & $fence.isSignaled() & ")"

proc `$`*(status: L0FenceStatus): string =
  case status
  of fsSignaled: "signaled"
  of fsNotSignaled: "not signaled"
  of fsNotReady: "not ready"
