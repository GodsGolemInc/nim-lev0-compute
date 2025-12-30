## Level Zero Unified Shared Memory (USM)
##
## High-level API for Level Zero Unified Shared Memory operations.
## USM provides a single address space accessible from both host and device.

import ffi/types
import ffi/level_zero
import errors
import context
import device
import command_list

type
  L0MemAdvice* = enum
    ## Memory advice for optimization hints
    lmaReadMostly           ## Memory will be read mostly
    lmaClearReadMostly      ## Clear read-mostly hint
    lmaPreferredLocation    ## Set preferred location
    lmaClearPreferredLocation  ## Clear preferred location
    lmaNonAtomicMostly      ## Non-atomic access pattern
    lmaClearNonAtomicMostly ## Clear non-atomic hint
    lmaBiasCached           ## Prefer cached access
    lmaBiasUncached         ## Prefer uncached access

  L0MemType* = enum
    ## Memory type classification
    lmtUnknown  ## Unknown memory type
    lmtHost     ## Host memory
    lmtDevice   ## Device memory
    lmtShared   ## Shared (unified) memory

  L0MemoryProperties* = object
    ## Properties of a memory allocation
    memType*: L0MemType
    id*: uint64
    pageSize*: uint64

  L0UnifiedBuffer* = ref object
    ## Unified memory buffer accessible from both host and device
    context*: L0Context
    device*: L0Device
    `ptr`*: pointer
    size*: csize_t
    isCached*: bool
    preferredDevice*: L0Device  ## nil means no preference

const
  defaultAlignment*: csize_t = 64
  NO_DEVICE* = L0Device(nil)

proc adviceToZe(advice: L0MemAdvice): ze_memory_advice_t =
  case advice
  of lmaReadMostly: ZE_MEMORY_ADVICE_SET_READ_MOSTLY
  of lmaClearReadMostly: ZE_MEMORY_ADVICE_CLEAR_READ_MOSTLY
  of lmaPreferredLocation: ZE_MEMORY_ADVICE_SET_PREFERRED_LOCATION
  of lmaClearPreferredLocation: ZE_MEMORY_ADVICE_CLEAR_PREFERRED_LOCATION
  of lmaNonAtomicMostly: ZE_MEMORY_ADVICE_SET_NON_ATOMIC_MOSTLY
  of lmaClearNonAtomicMostly: ZE_MEMORY_ADVICE_CLEAR_NON_ATOMIC_MOSTLY
  of lmaBiasCached: ZE_MEMORY_ADVICE_BIAS_CACHED
  of lmaBiasUncached: ZE_MEMORY_ADVICE_BIAS_UNCACHED

proc zeTypeToL0(t: ze_memory_type_t): L0MemType =
  case t
  of ZE_MEMORY_TYPE_UNKNOWN: lmtUnknown
  of ZE_MEMORY_TYPE_HOST: lmtHost
  of ZE_MEMORY_TYPE_DEVICE: lmtDevice
  of ZE_MEMORY_TYPE_SHARED: lmtShared

proc allocUnified*(ctx: L0Context, device: L0Device, size: csize_t,
                   alignment: csize_t = defaultAlignment,
                   cached: bool = true): NlzResult[L0UnifiedBuffer] =
  ## Allocate unified shared memory.
  if size == 0:
    return err[L0UnifiedBuffer](ekInvalidSize, "Cannot allocate zero bytes")

  var deviceDesc = ze_device_mem_alloc_desc_t(
    stype: ZE_STRUCTURE_TYPE_DEVICE_MEM_ALLOC_DESC,
    pNext: nil,
    flags: if cached: cuint(ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_CACHED)
           else: cuint(ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_UNCACHED),
    ordinal: 0
  )

  var hostDesc = ze_host_mem_alloc_desc_t(
    stype: ZE_STRUCTURE_TYPE_HOST_MEM_ALLOC_DESC,
    pNext: nil,
    flags: if cached: cuint(ZE_HOST_MEM_ALLOC_FLAG_BIAS_CACHED)
           else: cuint(ZE_HOST_MEM_ALLOC_FLAG_BIAS_UNCACHED)
  )

  var p: pointer
  let res = zeMemAllocShared(ctx.handle,
    cast[ptr ze_base_desc_t](addr deviceDesc),
    cast[ptr ze_base_desc_t](addr hostDesc),
    size, alignment, device.handle, addr p)
  if res != ZE_RESULT_SUCCESS:
    return err[L0UnifiedBuffer](ekMemoryAllocationFailed,
      "zeMemAllocShared failed", zeResult = res)

  ok(L0UnifiedBuffer(
    context: ctx,
    device: device,
    `ptr`: p,
    size: size,
    isCached: cached,
    preferredDevice: device
  ))

proc free*(buffer: L0UnifiedBuffer) =
  ## Free unified memory.
  if buffer.ptr != nil:
    discard zeMemFree(buffer.context.handle, buffer.ptr)

proc isValid*(buffer: L0UnifiedBuffer): bool =
  ## Check if buffer is valid.
  buffer.ptr != nil

proc getProperties*(ctx: L0Context, p: pointer): NlzResult[L0MemoryProperties] =
  ## Get properties of a memory allocation.
  var props = ze_memory_allocation_properties_t(
    stype: ZE_STRUCTURE_TYPE_DEVICE_MEM_ALLOC_DESC  # Used for query
  )
  var device: ze_device_handle_t

  let res = zeMemGetAllocProperties(ctx.handle, p, addr props, addr device)
  if res != ZE_RESULT_SUCCESS:
    return err[L0MemoryProperties](ekMemoryQueryFailed,
      "zeMemGetAllocProperties failed", zeResult = res)

  ok(L0MemoryProperties(
    memType: zeTypeToL0(props.`type`),
    id: props.id,
    pageSize: props.pageSize
  ))

proc getProperties*(buffer: L0UnifiedBuffer): NlzResult[L0MemoryProperties] =
  ## Get properties of a unified buffer.
  getProperties(buffer.context, buffer.ptr)

proc getAddressRange*(ctx: L0Context, p: pointer): NlzResult[(pointer, csize_t)] =
  ## Get the base address and size of an allocation.
  var base: pointer
  var size: csize_t

  let res = zeMemGetAddressRange(ctx.handle, p, addr base, addr size)
  if res != ZE_RESULT_SUCCESS:
    return err[(pointer, csize_t)](ekMemoryQueryFailed,
      "zeMemGetAddressRange failed", zeResult = res)

  ok((base, size))

proc prefetch*(cmdList: L0CommandList, buffer: L0UnifiedBuffer,
               offset: csize_t = 0, size: csize_t = 0): NlzResult[void] =
  ## Append a memory prefetch command.
  ## If size is 0, prefetches the entire buffer from offset.
  let prefetchSize = if size == 0: buffer.size - offset else: size
  let p = cast[pointer](cast[uint](buffer.ptr) + offset)

  let res = zeCommandListAppendMemoryPrefetch(cmdList.handle, p, prefetchSize)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekPrefetchFailed,
      "zeCommandListAppendMemoryPrefetch failed", zeResult = res)

  ok()

proc prefetch*(cmdList: L0CommandList, p: pointer, size: csize_t): NlzResult[void] =
  ## Append a memory prefetch command for raw pointer.
  let res = zeCommandListAppendMemoryPrefetch(cmdList.handle, p, size)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekPrefetchFailed,
      "zeCommandListAppendMemoryPrefetch failed", zeResult = res)

  ok()

proc advise*(cmdList: L0CommandList, device: L0Device, buffer: L0UnifiedBuffer,
             advice: L0MemAdvice, offset: csize_t = 0, size: csize_t = 0): NlzResult[void] =
  ## Append a memory advice command.
  ## If size is 0, applies to the entire buffer from offset.
  let adviseSize = if size == 0: buffer.size - offset else: size
  let p = cast[pointer](cast[uint](buffer.ptr) + offset)

  let res = zeCommandListAppendMemAdvise(cmdList.handle, device.handle,
    p, adviseSize, adviceToZe(advice))
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekMemoryAdviceFailed,
      "zeCommandListAppendMemAdvise failed", zeResult = res)

  ok()

proc advise*(cmdList: L0CommandList, device: L0Device, p: pointer,
             size: csize_t, advice: L0MemAdvice): NlzResult[void] =
  ## Append a memory advice command for raw pointer.
  let res = zeCommandListAppendMemAdvise(cmdList.handle, device.handle,
    p, size, adviceToZe(advice))
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekMemoryAdviceFailed,
      "zeCommandListAppendMemAdvise failed", zeResult = res)

  ok()

proc makeResident*(ctx: L0Context, device: L0Device, buffer: L0UnifiedBuffer,
                   offset: csize_t = 0, size: csize_t = 0): NlzResult[void] =
  ## Make memory resident on the specified device.
  let resSize = if size == 0: buffer.size - offset else: size
  let p = cast[pointer](cast[uint](buffer.ptr) + offset)

  let res = zeContextMakeMemoryResident(ctx.handle, device.handle, p, resSize)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekResidencyFailed,
      "zeContextMakeMemoryResident failed", zeResult = res)

  ok()

proc makeResident*(ctx: L0Context, device: L0Device, p: pointer,
                   size: csize_t): NlzResult[void] =
  ## Make memory resident on the specified device (raw pointer).
  let res = zeContextMakeMemoryResident(ctx.handle, device.handle, p, size)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekResidencyFailed,
      "zeContextMakeMemoryResident failed", zeResult = res)

  ok()

proc evict*(ctx: L0Context, device: L0Device, buffer: L0UnifiedBuffer,
            offset: csize_t = 0, size: csize_t = 0): NlzResult[void] =
  ## Evict memory from the specified device.
  let evictSize = if size == 0: buffer.size - offset else: size
  let p = cast[pointer](cast[uint](buffer.ptr) + offset)

  let res = zeContextEvictMemory(ctx.handle, device.handle, p, evictSize)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekResidencyFailed,
      "zeContextEvictMemory failed", zeResult = res)

  ok()

proc evict*(ctx: L0Context, device: L0Device, p: pointer,
            size: csize_t): NlzResult[void] =
  ## Evict memory from the specified device (raw pointer).
  let res = zeContextEvictMemory(ctx.handle, device.handle, p, size)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekResidencyFailed,
      "zeContextEvictMemory failed", zeResult = res)

  ok()

proc `$`*(buffer: L0UnifiedBuffer): string =
  result = "L0UnifiedBuffer(size=" & $buffer.size
  if buffer.isCached:
    result &= ", cached"
  else:
    result &= ", uncached"
  result &= ")"

proc `$`*(props: L0MemoryProperties): string =
  "L0MemoryProperties(type=" & $props.memType &
    ", id=" & $props.id &
    ", pageSize=" & $props.pageSize & ")"

proc `$`*(advice: L0MemAdvice): string =
  case advice
  of lmaReadMostly: "ReadMostly"
  of lmaClearReadMostly: "ClearReadMostly"
  of lmaPreferredLocation: "PreferredLocation"
  of lmaClearPreferredLocation: "ClearPreferredLocation"
  of lmaNonAtomicMostly: "NonAtomicMostly"
  of lmaClearNonAtomicMostly: "ClearNonAtomicMostly"
  of lmaBiasCached: "BiasCached"
  of lmaBiasUncached: "BiasUncached"

proc `$`*(memType: L0MemType): string =
  case memType
  of lmtUnknown: "Unknown"
  of lmtHost: "Host"
  of lmtDevice: "Device"
  of lmtShared: "Shared"
