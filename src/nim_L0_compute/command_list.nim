## Level Zero Command List Management
##
## High-level API for Level Zero command list operations.
## Command lists are used to record commands for later execution.

import ffi/types
import ffi/level_zero
import errors
import context
import device
import command_queue
import kernel

type
  L0CommandListFlags* = enum
    clfNone = 0x00                  ## No flags
    clfRelaxedOrdering = 0x01       ## Relaxed ordering
    clfMaximizeThroughput = 0x02    ## Maximize throughput
    clfExplicitOnly = 0x04          ## Explicit only

  L0CommandListKind* = enum
    clkRegular    ## Regular command list (must be closed before execution)
    clkImmediate  ## Immediate command list (executes immediately)

  L0CommandList* = ref object
    handle*: ze_command_list_handle_t
    context*: L0Context
    device*: L0Device
    kind*: L0CommandListKind
    flags*: L0CommandListFlags
    ordinal*: uint32

  L0CommandListDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    commandQueueGroupOrdinal: uint32
    flags: uint32

proc newL0CommandList*(ctx: L0Context, dev: L0Device,
                       flags: L0CommandListFlags = clfNone,
                       ordinal: uint32 = 0): NlzResult[L0CommandList] =
  ## Create a new regular command list.
  var cmdList: ze_command_list_handle_t
  var desc = L0CommandListDesc(
    stype: ZE_STRUCTURE_TYPE_COMMAND_LIST_DESC,
    pNext: nil,
    commandQueueGroupOrdinal: ordinal,
    flags: flags.uint32
  )

  let res = zeCommandListCreate(ctx.handle, dev.handle,
    cast[ptr ze_base_desc_t](addr desc), addr cmdList)
  if res != ZE_RESULT_SUCCESS:
    return err[L0CommandList](ekCommandListCreationFailed,
      "zeCommandListCreate failed", zeResult = res)

  ok(L0CommandList(
    handle: cmdList,
    context: ctx,
    device: dev,
    kind: clkRegular,
    flags: flags,
    ordinal: ordinal
  ))

proc newImmediateCommandList*(ctx: L0Context, dev: L0Device,
                              mode: L0CommandQueueMode = cqmDefault,
                              priority: L0CommandQueuePriority = cqpNormal,
                              ordinal: uint32 = 0): NlzResult[L0CommandList] =
  ## Create an immediate command list that executes commands immediately.
  var cmdList: ze_command_list_handle_t

  # For immediate command list, we use command queue descriptor
  type L0ImmediateDesc = object
    stype: ze_structure_type_t
    pNext: pointer
    ordinal: uint32
    index: uint32
    flags: uint32
    mode: ze_command_queue_mode_t
    priority: ze_command_queue_priority_t

  var desc = L0ImmediateDesc(
    stype: ZE_STRUCTURE_TYPE_COMMAND_QUEUE_DESC,
    pNext: nil,
    ordinal: ordinal,
    index: 0,
    flags: 0,
    mode: ze_command_queue_mode_t(mode.ord),
    priority: ze_command_queue_priority_t(priority.ord)
  )

  let res = zeCommandListCreateImmediate(ctx.handle, dev.handle,
    cast[ptr ze_base_desc_t](addr desc), addr cmdList)
  if res != ZE_RESULT_SUCCESS:
    return err[L0CommandList](ekCommandListCreationFailed,
      "zeCommandListCreateImmediate failed", zeResult = res)

  ok(L0CommandList(
    handle: cmdList,
    context: ctx,
    device: dev,
    kind: clkImmediate,
    flags: clfNone,
    ordinal: ordinal
  ))

proc destroy*(cmdList: L0CommandList): NlzResult[void] =
  ## Destroy a command list.
  if cmdList.handle == ze_command_list_handle_t(nil):
    return ok()
  let res = zeCommandListDestroy(cmdList.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListDestroy failed", zeResult = res)
  cmdList.handle = ze_command_list_handle_t(nil)
  ok()

proc close*(cmdList: L0CommandList): NlzResult[void] =
  ## Close a command list, making it ready for execution.
  ## Only needed for regular command lists, not immediate.
  if cmdList.kind == clkImmediate:
    return ok()  # Immediate lists don't need closing
  let res = zeCommandListClose(cmdList.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListClose failed", zeResult = res)
  ok()

proc reset*(cmdList: L0CommandList): NlzResult[void] =
  ## Reset a command list to allow re-recording of commands.
  let res = zeCommandListReset(cmdList.handle)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListReset failed", zeResult = res)
  ok()

proc appendMemoryCopy*(cmdList: L0CommandList, dst: pointer, src: pointer,
                       size: int): NlzResult[void] =
  ## Append a memory copy command.
  let res = zeCommandListAppendMemoryCopy(cmdList.handle, dst, src, size.csize_t,
    ZE_EVENT_NULL, 0, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListAppendMemoryCopy failed", zeResult = res)
  ok()

proc appendMemoryFill*(cmdList: L0CommandList, dst: pointer,
                       pattern: pointer, patternSize: int,
                       size: int): NlzResult[void] =
  ## Append a memory fill command.
  let res = zeCommandListAppendMemoryFill(cmdList.handle, dst, pattern,
    patternSize.csize_t, size.csize_t, ZE_EVENT_NULL, 0, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListAppendMemoryFill failed", zeResult = res)
  ok()

proc appendBarrier*(cmdList: L0CommandList): NlzResult[void] =
  ## Append a barrier command to synchronize all prior commands.
  let res = zeCommandListAppendBarrier(cmdList.handle, ZE_EVENT_NULL, 0, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListAppendBarrier failed", zeResult = res)
  ok()

proc appendLaunchKernel*(cmdList: L0CommandList, kernel: L0Kernel,
                         groupCountX: uint32, groupCountY: uint32 = 1,
                         groupCountZ: uint32 = 1): NlzResult[void] =
  ## Append a kernel launch command.
  var groupCount = ze_group_count_t(
    groupCountX: groupCountX,
    groupCountY: groupCountY,
    groupCountZ: groupCountZ
  )
  let res = zeCommandListAppendLaunchKernel(cmdList.handle, kernel.handle,
    addr groupCount, ZE_EVENT_NULL, 0, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandListOperationFailed, "zeCommandListAppendLaunchKernel failed", zeResult = res)
  ok()

proc execute*(cmdList: L0CommandList, queue: L0CommandQueue): NlzResult[void] =
  ## Execute a command list on a queue.
  ## The command list must be closed first (for regular lists).
  var cmdListHandle = cmdList.handle
  let res = zeCommandQueueExecuteCommandLists(queue.handle, 1, addr cmdListHandle, ZE_FENCE_NULL)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekCommandQueueOperationFailed, "zeCommandQueueExecuteCommandLists failed", zeResult = res)
  ok()

proc executeAndSync*(cmdList: L0CommandList, queue: L0CommandQueue,
                     timeout: uint64 = high(uint64)): NlzResult[void] =
  ## Execute a command list and wait for completion.
  let execRes = cmdList.execute(queue)
  if execRes.isErr:
    return execRes
  queue.synchronize(timeout)

proc isValid*(cmdList: L0CommandList): bool =
  ## Check if the command list is valid.
  cmdList.handle != ze_command_list_handle_t(nil)

proc isImmediate*(cmdList: L0CommandList): bool =
  ## Check if this is an immediate command list.
  cmdList.kind == clkImmediate

proc `$`*(cmdList: L0CommandList): string =
  let kindStr = if cmdList.kind == clkImmediate: "immediate" else: "regular"
  "L0CommandList(kind=" & kindStr & ", ordinal=" & $cmdList.ordinal & ")"
