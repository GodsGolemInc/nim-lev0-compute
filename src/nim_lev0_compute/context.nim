## Level Zero Context Management
##
## High-level API for Level Zero context lifecycle management.

import ffi/types
import ffi/level_zero
import errors
import device

type
  L0Context* = ref object
    driver*: L0Driver
    handle*: ze_context_handle_t

proc newL0Context*(driver: L0Driver): NlzResult[L0Context] =
  ## Create a new Level Zero context.
  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_CONTEXT_DESC

  var ctx: ze_context_handle_t
  let res = zeContextCreate(driver.handle, addr desc, addr ctx)
  if res != ZE_RESULT_SUCCESS:
    return err[L0Context](ekContextCreationFailed, "zeContextCreate failed", zeResult = res)

  ok(L0Context(driver: driver, handle: ctx))

proc destroy*(ctx: L0Context) =
  ## Destroy a Level Zero context.
  if ctx.handle != ZE_CONTEXT_NULL:
    discard zeContextDestroy(ctx.handle)

proc `$`*(ctx: L0Context): string =
  "L0Context(driver=" & $cast[uint64](ctx.driver.handle) & ")"
