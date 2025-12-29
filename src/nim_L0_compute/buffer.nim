## Level Zero Buffer Management
##
## High-level API for Level Zero memory allocation and management.

import ffi/types
import ffi/level_zero
import errors
import device
import context

type
  L0MemoryType* = enum
    lmtDevice   ## Device-local memory
    lmtHost     ## Host memory (visible to device)
    lmtShared   ## Shared memory (unified)

  L0Buffer* = ref object
    context*: L0Context
    device*: L0Device
    ptr*: pointer
    size*: csize_t
    memType*: L0MemoryType

  L0DeviceBuffer* = ref object
    context*: L0Context
    device*: L0Device
    ptr*: pointer
    size*: csize_t

  L0HostBuffer* = ref object
    context*: L0Context
    ptr*: pointer
    size*: csize_t

  L0SharedBuffer* = ref object
    context*: L0Context
    device*: L0Device
    ptr*: pointer
    size*: csize_t

const
  defaultAlignment*: csize_t = 64

proc allocDevice*(ctx: L0Context, device: L0Device, size: csize_t,
                  alignment: csize_t = defaultAlignment): NlzResult[L0DeviceBuffer] =
  ## Allocate device-local memory.
  if size == 0:
    return err[L0DeviceBuffer](ekInvalidSize, "Cannot allocate zero bytes")

  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_DEVICE_MEM_ALLOC_DESC

  var p: pointer
  let res = zeMemAllocDevice(ctx.handle, addr desc, size, alignment, device.handle, addr p)
  if res != ZE_RESULT_SUCCESS:
    return err[L0DeviceBuffer](ekMemoryAllocationFailed, "zeMemAllocDevice failed", zeResult = res)

  ok(L0DeviceBuffer(context: ctx, device: device, `ptr`: p, size: size))

proc allocHost*(ctx: L0Context, size: csize_t,
                alignment: csize_t = defaultAlignment): NlzResult[L0HostBuffer] =
  ## Allocate host memory accessible by the device.
  if size == 0:
    return err[L0HostBuffer](ekInvalidSize, "Cannot allocate zero bytes")

  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_HOST_MEM_ALLOC_DESC

  var p: pointer
  let res = zeMemAllocHost(ctx.handle, addr desc, size, alignment, addr p)
  if res != ZE_RESULT_SUCCESS:
    return err[L0HostBuffer](ekMemoryAllocationFailed, "zeMemAllocHost failed", zeResult = res)

  ok(L0HostBuffer(context: ctx, `ptr`: p, size: size))

proc allocShared*(ctx: L0Context, device: L0Device, size: csize_t,
                  alignment: csize_t = defaultAlignment): NlzResult[L0SharedBuffer] =
  ## Allocate shared (unified) memory.
  if size == 0:
    return err[L0SharedBuffer](ekInvalidSize, "Cannot allocate zero bytes")

  var deviceDesc: ze_base_desc_t
  deviceDesc.stype = ZE_STRUCTURE_TYPE_DEVICE_MEM_ALLOC_DESC

  var hostDesc: ze_base_desc_t
  hostDesc.stype = ZE_STRUCTURE_TYPE_HOST_MEM_ALLOC_DESC

  var p: pointer
  let res = zeMemAllocShared(ctx.handle, addr deviceDesc, addr hostDesc, size, alignment, device.handle, addr p)
  if res != ZE_RESULT_SUCCESS:
    return err[L0SharedBuffer](ekMemoryAllocationFailed, "zeMemAllocShared failed", zeResult = res)

  ok(L0SharedBuffer(context: ctx, device: device, `ptr`: p, size: size))

proc free*(buffer: L0DeviceBuffer) =
  ## Free device memory.
  if buffer.ptr != nil:
    discard zeMemFree(buffer.context.handle, buffer.ptr)

proc free*(buffer: L0HostBuffer) =
  ## Free host memory.
  if buffer.ptr != nil:
    discard zeMemFree(buffer.context.handle, buffer.ptr)

proc free*(buffer: L0SharedBuffer) =
  ## Free shared memory.
  if buffer.ptr != nil:
    discard zeMemFree(buffer.context.handle, buffer.ptr)

proc `$`*(buffer: L0DeviceBuffer): string =
  "L0DeviceBuffer(size=" & $buffer.size & ")"

proc `$`*(buffer: L0HostBuffer): string =
  "L0HostBuffer(size=" & $buffer.size & ")"

proc `$`*(buffer: L0SharedBuffer): string =
  "L0SharedBuffer(size=" & $buffer.size & ")"
