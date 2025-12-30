## Intel Level Zero API FFI Bindings
##
## Low-level bindings to Intel Level Zero API functions.

import types

const
  zeLib* = when defined(windows):
    "ze_loader.dll"
  else:
    "libze_loader.so"

# Initialization
proc zeInit*(flags: cuint): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Driver Management
proc zeDriverGet*(pCount: ptr uint32, phDrivers: ptr ze_driver_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeDriverGetApiVersion*(hDriver: ze_driver_handle_t, version: ptr ze_api_version_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Device Management
proc zeDeviceGet*(hDriver: ze_driver_handle_t, pCount: ptr uint32, phDevices: ptr ze_device_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeDeviceGetProperties*(hDevice: ze_device_handle_t, pDeviceProperties: ptr ze_device_properties_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeDeviceGetComputeProperties*(hDevice: ze_device_handle_t, pComputeProperties: ptr ze_device_compute_properties_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Context Management
proc zeContextCreate*(hDriver: ze_driver_handle_t, desc: ptr ze_base_desc_t, phContext: ptr ze_context_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeContextDestroy*(hContext: ze_context_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Command Queue Management
proc zeCommandQueueCreate*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, desc: ptr ze_base_desc_t, phCommandQueue: ptr ze_command_queue_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandQueueDestroy*(hCommandQueue: ze_command_queue_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandQueueExecuteCommandLists*(hCommandQueue: ze_command_queue_handle_t, numCommandLists: uint32, phCommandLists: ptr ze_command_list_handle_t, hFence: ze_fence_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandQueueSynchronize*(hCommandQueue: ze_command_queue_handle_t, timeout: uint64): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Command List Management
proc zeCommandListCreate*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, desc: ptr ze_base_desc_t, phCommandList: ptr ze_command_list_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListCreateImmediate*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, altdesc: ptr ze_base_desc_t, phCommandList: ptr ze_command_list_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListDestroy*(hCommandList: ze_command_list_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListClose*(hCommandList: ze_command_list_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListReset*(hCommandList: ze_command_list_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Memory Management
proc zeMemAllocDevice*(hContext: ze_context_handle_t, device_desc: ptr ze_base_desc_t, size: csize_t, alignment: csize_t, hDevice: ze_device_handle_t, pptr: ptr pointer): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeMemAllocHost*(hContext: ze_context_handle_t, host_desc: ptr ze_base_desc_t, size: csize_t, alignment: csize_t, pptr: ptr pointer): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeMemAllocShared*(hContext: ze_context_handle_t, device_desc: ptr ze_base_desc_t, host_desc: ptr ze_base_desc_t, size: csize_t, alignment: csize_t, hDevice: ze_device_handle_t, pptr: ptr pointer): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeMemFree*(hContext: ze_context_handle_t, p: pointer): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Memory Properties and Advice (USM)
proc zeMemGetAllocProperties*(hContext: ze_context_handle_t, p: pointer, pMemAllocProperties: ptr ze_memory_allocation_properties_t, phDevice: ptr ze_device_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeMemGetAddressRange*(hContext: ze_context_handle_t, p: pointer, pBase: ptr pointer, pSize: ptr csize_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Memory Prefetch and Residency
proc zeCommandListAppendMemoryPrefetch*(hCommandList: ze_command_list_handle_t, p: pointer, size: csize_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListAppendMemAdvise*(hCommandList: ze_command_list_handle_t, hDevice: ze_device_handle_t, p: pointer, size: csize_t, advice: ze_memory_advice_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeContextMakeMemoryResident*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, p: pointer, size: csize_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeContextEvictMemory*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, p: pointer, size: csize_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Copy commands
proc zeCommandListAppendMemoryCopy*(hCommandList: ze_command_list_handle_t, dstptr: pointer, srcptr: pointer, size: csize_t, hSignalEvent: ze_event_handle_t, numWaitEvents: uint32, phWaitEvents: ptr ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListAppendMemoryFill*(hCommandList: ze_command_list_handle_t, p: pointer, pattern: pointer, pattern_size: csize_t, size: csize_t, hSignalEvent: ze_event_handle_t, numWaitEvents: uint32, phWaitEvents: ptr ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeCommandListAppendBarrier*(hCommandList: ze_command_list_handle_t, hSignalEvent: ze_event_handle_t, numWaitEvents: uint32, phWaitEvents: ptr ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Module Management
proc zeModuleCreate*(hContext: ze_context_handle_t, hDevice: ze_device_handle_t, desc: ptr ze_base_desc_t, phModule: ptr ze_module_handle_t, phBuildLog: ptr ze_module_build_log_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeModuleDestroy*(hModule: ze_module_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeModuleBuildLogDestroy*(hModuleBuildLog: ze_module_build_log_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeModuleBuildLogGetString*(hModuleBuildLog: ze_module_build_log_handle_t, pSize: ptr csize_t, pBuildLog: cstring): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Kernel Management
proc zeKernelCreate*(hModule: ze_module_handle_t, desc: ptr ze_base_desc_t, phKernel: ptr ze_kernel_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeKernelDestroy*(hKernel: ze_kernel_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeKernelSetGroupSize*(hKernel: ze_kernel_handle_t, groupSizeX: uint32, groupSizeY: uint32, groupSizeZ: uint32): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeKernelSetArgumentValue*(hKernel: ze_kernel_handle_t, argIndex: uint32, argSize: csize_t, pArgValue: pointer): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Kernel Launch
proc zeCommandListAppendLaunchKernel*(hCommandList: ze_command_list_handle_t, hKernel: ze_kernel_handle_t, pLaunchFuncArgs: ptr ze_group_count_t, hSignalEvent: ze_event_handle_t, numWaitEvents: uint32, phWaitEvents: ptr ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Event Pool and Event Management
proc zeEventPoolCreate*(hContext: ze_context_handle_t, desc: ptr ze_base_desc_t, numDevices: uint32, phDevices: ptr ze_device_handle_t, phEventPool: ptr ze_event_pool_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventPoolDestroy*(hEventPool: ze_event_pool_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventCreate*(hEventPool: ze_event_pool_handle_t, desc: ptr ze_base_desc_t, phEvent: ptr ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventDestroy*(hEvent: ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventHostSignal*(hEvent: ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventHostSynchronize*(hEvent: ze_event_handle_t, timeout: uint64): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventQueryStatus*(hEvent: ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeEventHostReset*(hEvent: ze_event_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Kernel Timestamp Query
proc zeEventQueryKernelTimestamp*(hEvent: ze_event_handle_t, dstptr: ptr ze_kernel_timestamp_result_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}

# Fence Management
proc zeFenceCreate*(hCommandQueue: ze_command_queue_handle_t, desc: ptr ze_base_desc_t, phFence: ptr ze_fence_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeFenceDestroy*(hFence: ze_fence_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeFenceHostSynchronize*(hFence: ze_fence_handle_t, timeout: uint64): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeFenceQueryStatus*(hFence: ze_fence_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
proc zeFenceReset*(hFence: ze_fence_handle_t): ze_result_t {.cdecl, dynlib: zeLib, importc.}
