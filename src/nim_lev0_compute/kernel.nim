## Level Zero Kernel Management
##
## High-level API for Level Zero kernel operations.

import ffi/types
import ffi/level_zero
import errors
import module

type
  L0Kernel* = ref object
    module*: L0Module
    handle*: ze_kernel_handle_t
    name*: string
    groupSize*: tuple[x, y, z: uint32]

proc createKernel*(module: L0Module, name: string): NlzResult[L0Kernel] =
  ## Create a kernel from a module by name.
  if name.len == 0:
    return err[L0Kernel](ekInvalidKernelName, "Empty kernel name")

  var desc: ze_base_desc_t
  desc.stype = ZE_STRUCTURE_TYPE_KERNEL_DESC

  var kernelHandle: ze_kernel_handle_t
  let res = zeKernelCreate(module.handle, addr desc, addr kernelHandle)
  if res != ZE_RESULT_SUCCESS:
    return err[L0Kernel](ekKernelCreationFailed, "zeKernelCreate failed for: " & name, zeResult = res)

  ok(L0Kernel(
    module: module,
    handle: kernelHandle,
    name: name,
    groupSize: (1'u32, 1'u32, 1'u32)
  ))

proc destroy*(kernel: L0Kernel) =
  ## Destroy a Level Zero kernel.
  if kernel.handle != ZE_KERNEL_NULL:
    discard zeKernelDestroy(kernel.handle)

proc setGroupSize*(kernel: L0Kernel, x, y, z: uint32): NlzResult[void] =
  ## Set the group size (work-group dimensions) for the kernel.
  let res = zeKernelSetGroupSize(kernel.handle, x, y, z)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekKernelOperationFailed, "zeKernelSetGroupSize failed", zeResult = res)
  kernel.groupSize = (x, y, z)
  ok()

proc setArgument*(kernel: L0Kernel, index: uint32, value: pointer, size: csize_t): NlzResult[void] =
  ## Set a kernel argument by index.
  let res = zeKernelSetArgumentValue(kernel.handle, index, size, value)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekKernelOperationFailed, "zeKernelSetArgumentValue failed", zeResult = res)
  ok()

proc setArgumentBuffer*(kernel: L0Kernel, index: uint32, bufferPtr: pointer): NlzResult[void] =
  ## Set a buffer kernel argument by index.
  var ptrValue = bufferPtr
  let res = zeKernelSetArgumentValue(kernel.handle, index, sizeof(pointer).csize_t, addr ptrValue)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekKernelOperationFailed, "zeKernelSetArgumentValue failed for buffer", zeResult = res)
  ok()

proc setArgumentValue*[T](kernel: L0Kernel, index: uint32, value: T): NlzResult[void] =
  ## Set a scalar kernel argument by index.
  var v = value
  kernel.setArgument(index, addr v, sizeof(T).csize_t)

proc `$`*(kernel: L0Kernel): string =
  "L0Kernel(name=" & kernel.name & ", groupSize=" &
    $kernel.groupSize.x & "x" & $kernel.groupSize.y & "x" & $kernel.groupSize.z & ")"
