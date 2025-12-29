## Level Zero Command Queue Management
##
## High-level API for Level Zero command queue operations.

import ffi/types
import ffi/level_zero
import errors
import context
import device

type
  L0CommandQueueMode* = enum
    cqmDefault = 0       ## Default mode
    cqmSynchronous = 1   ## Synchronous mode
    cqmAsynchronous = 2  ## Asynchronous mode

  L0CommandQueuePriority* = enum
    cqpNormal = 0        ## Normal priority
    cqpLow = 1           ## Low priority
    cqpHigh = 2          ## High priority

  L0CommandQueue* = ref object
    handle*: ze_command_queue_handle_t
    context*: L0Context
    device*: L0Device
    mode*: L0CommandQueueMode
    priority*: L0CommandQueuePriority
    ordinal*: uint32      ## Command queue group ordinal

  L0CommandQueueDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    ordinal: uint32
    index: uint32
    flags: uint32
    mode: ze_command_queue_mode_t
    priority: ze_command_queue_priority_t

proc newL0CommandQueue*(ctx: L0Context, dev: L0Device,
                        mode: L0CommandQueueMode = cqmDefault,
                        priority: L0CommandQueuePriority = cqpNormal,
                        ordinal: uint32 = 0): NlzResult[L0CommandQueue] =
  ## Create a new command queue.
  var queue: ze_command_queue_handle_t
  var desc = L0CommandQueueDesc(
    stype: ZE_STRUCTURE_TYPE_COMMAND_QUEUE_DESC,
    pNext: nil,
    ordinal: ordinal,
    index: 0,
    flags: 0,
    mode: ze_command_queue_mode_t(mode.ord),
    priority: ze_command_queue_priority_t(priority.ord)
  )

  let res = zeCommandQueueCreate(ctx.handle, dev.handle,
    cast[ptr ze_base_desc_t](addr desc), addr queue)
  if res != ZE_RESULT_SUCCESS:
    return err[L0CommandQueue](ekCommandQueueCreationFailed,
      "zeCommandQueueCreate failed", zeResult = res)

  ok(L0CommandQueue(
    handle: queue,
    context: ctx,
    device: dev,
    mode: mode,
    priority: priority,
    ordinal: ordinal
  ))

proc destroy*(queue: L0CommandQueue): NlzResult[void] =
  ## Destroy a command queue.
  if queue.handle == ze_command_queue_handle_t(nil):
    return ok()
  let res = zeCommandQueueDestroy(queue.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandQueueOperationFailed, "zeCommandQueueDestroy failed", zeResult = res)
  queue.handle = ze_command_queue_handle_t(nil)
  ok()

proc synchronize*(queue: L0CommandQueue, timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Wait for all commands in the queue to complete.
  let res = zeCommandQueueSynchronize(queue.handle, timeout)
  if res == ZE_RESULT_NOT_READY:
    return err[void](ekNotReady, "Queue not ready", zeResult = res)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandQueueOperationFailed, "zeCommandQueueSynchronize failed", zeResult = res)
  ok()

proc isReady*(queue: L0CommandQueue): bool =
  ## Check if all commands have completed.
  let res = zeCommandQueueSynchronize(queue.handle, 0)
  res == ZE_RESULT_SUCCESS

proc isValid*(queue: L0CommandQueue): bool =
  ## Check if the queue is valid.
  queue.handle != ze_command_queue_handle_t(nil)

proc `$`*(queue: L0CommandQueue): string =
  "L0CommandQueue(mode=" & $queue.mode & ", priority=" & $queue.priority &
    ", ordinal=" & $queue.ordinal & ")"
