## Intel Level Zero API FFI Types
##
## Low-level type definitions for Level Zero API bindings.

import strutils

type
  # Opaque handle types
  ze_driver_handle_t* = distinct pointer
  ze_device_handle_t* = distinct pointer
  ze_context_handle_t* = distinct pointer
  ze_command_queue_handle_t* = distinct pointer
  ze_command_list_handle_t* = distinct pointer
  ze_module_handle_t* = distinct pointer
  ze_module_build_log_handle_t* = distinct pointer
  ze_kernel_handle_t* = distinct pointer
  ze_event_pool_handle_t* = distinct pointer
  ze_event_handle_t* = distinct pointer
  ze_fence_handle_t* = distinct pointer
  ze_image_handle_t* = distinct pointer
  ze_sampler_handle_t* = distinct pointer

  ## Level Zero result codes
  ze_result_t* {.size: sizeof(cint).} = enum
    ZE_RESULT_SUCCESS = 0x0
    ZE_RESULT_NOT_READY = 0x1
    ZE_RESULT_ERROR_UNINITIALIZED = 0x78000001
    ZE_RESULT_ERROR_DEVICE_LOST = 0x70020000
    ZE_RESULT_ERROR_OUT_OF_HOST_MEMORY = 0x70020001
    ZE_RESULT_ERROR_OUT_OF_DEVICE_MEMORY = 0x70020002
    ZE_RESULT_ERROR_MODULE_BUILD_FAILURE = 0x70020003
    ZE_RESULT_ERROR_MODULE_LINK_FAILURE = 0x70020004
    ZE_RESULT_ERROR_DEVICE_REQUIRES_RESET = 0x70020005
    ZE_RESULT_ERROR_DEVICE_IN_LOW_POWER_STATE = 0x70020006
    ZE_RESULT_ERROR_INSUFFICIENT_PERMISSIONS = 0x70010000
    ZE_RESULT_ERROR_NOT_AVAILABLE = 0x70010001
    ZE_RESULT_ERROR_DEPENDENCY_UNAVAILABLE = 0x70020007
    ZE_RESULT_ERROR_INVALID_NULL_HANDLE = 0x78000002
    ZE_RESULT_ERROR_HANDLE_OBJECT_IN_USE = 0x78000003
    ZE_RESULT_ERROR_INVALID_NULL_POINTER = 0x78000004
    ZE_RESULT_ERROR_INVALID_SIZE = 0x78000005
    ZE_RESULT_ERROR_UNSUPPORTED_SIZE = 0x78000006
    ZE_RESULT_ERROR_UNSUPPORTED_ALIGNMENT = 0x78000007
    ZE_RESULT_ERROR_INVALID_SYNCHRONIZATION_OBJECT = 0x78000008
    ZE_RESULT_ERROR_INVALID_ENUMERATION = 0x78000009
    ZE_RESULT_ERROR_UNSUPPORTED_ENUMERATION = 0x7800000a
    ZE_RESULT_ERROR_UNSUPPORTED_IMAGE_FORMAT = 0x7800000b
    ZE_RESULT_ERROR_INVALID_NATIVE_BINARY = 0x7800000c
    ZE_RESULT_ERROR_INVALID_GLOBAL_NAME = 0x7800000d
    ZE_RESULT_ERROR_INVALID_KERNEL_NAME = 0x7800000e
    ZE_RESULT_ERROR_INVALID_FUNCTION_NAME = 0x7800000f
    ZE_RESULT_ERROR_INVALID_GROUP_SIZE_DIMENSION = 0x78000010
    ZE_RESULT_ERROR_INVALID_GLOBAL_WIDTH_DIMENSION = 0x78000011
    ZE_RESULT_ERROR_INVALID_KERNEL_ARGUMENT_INDEX = 0x78000012
    ZE_RESULT_ERROR_INVALID_KERNEL_ARGUMENT_SIZE = 0x78000013
    ZE_RESULT_ERROR_INVALID_KERNEL_ATTRIBUTE_VALUE = 0x78000014
    ZE_RESULT_ERROR_INVALID_MODULE_UNLINKED = 0x78000015
    ZE_RESULT_ERROR_INVALID_COMMAND_LIST_TYPE = 0x78000016
    ZE_RESULT_ERROR_OVERLAPPING_REGIONS = 0x78000017
    ZE_RESULT_ERROR_UNKNOWN = 0x7ffffffe
    ZE_RESULT_FORCE_UINT32 = 0x7fffffff

  ## Initialization flags
  ze_init_flags_t* {.size: sizeof(cuint).} = enum
    ZE_INIT_FLAG_GPU_ONLY = 0x01
    ZE_INIT_FLAG_VPU_ONLY = 0x02

  ## API version
  ze_api_version_t* {.size: sizeof(cuint).} = enum
    ZE_API_VERSION_1_0 = 0x00010000
    ZE_API_VERSION_1_1 = 0x00010001
    ZE_API_VERSION_1_2 = 0x00010002
    ZE_API_VERSION_1_3 = 0x00010003
    ZE_API_VERSION_1_4 = 0x00010004
    ZE_API_VERSION_1_5 = 0x00010005
    ZE_API_VERSION_1_6 = 0x00010006
    ZE_API_VERSION_1_7 = 0x00010007

  ## Device type
  ze_device_type_t* {.size: sizeof(cint).} = enum
    ZE_DEVICE_TYPE_GPU = 1
    ZE_DEVICE_TYPE_CPU = 2
    ZE_DEVICE_TYPE_FPGA = 3
    ZE_DEVICE_TYPE_MCA = 4
    ZE_DEVICE_TYPE_VPU = 5

  ## Memory type
  ze_memory_type_t* {.size: sizeof(cint).} = enum
    ZE_MEMORY_TYPE_UNKNOWN = 0
    ZE_MEMORY_TYPE_HOST = 1
    ZE_MEMORY_TYPE_DEVICE = 2
    ZE_MEMORY_TYPE_SHARED = 3

  ## Memory access capabilities
  ze_memory_access_cap_flags_t* {.size: sizeof(cuint).} = enum
    ZE_MEMORY_ACCESS_CAP_FLAG_RW = 0x01
    ZE_MEMORY_ACCESS_CAP_FLAG_ATOMIC = 0x02
    ZE_MEMORY_ACCESS_CAP_FLAG_CONCURRENT = 0x04
    ZE_MEMORY_ACCESS_CAP_FLAG_CONCURRENT_ATOMIC = 0x08

  ## Command queue mode
  ze_command_queue_mode_t* {.size: sizeof(cint).} = enum
    ZE_COMMAND_QUEUE_MODE_DEFAULT = 0
    ZE_COMMAND_QUEUE_MODE_SYNCHRONOUS = 1
    ZE_COMMAND_QUEUE_MODE_ASYNCHRONOUS = 2

  ## Command queue priority
  ze_command_queue_priority_t* {.size: sizeof(cint).} = enum
    ZE_COMMAND_QUEUE_PRIORITY_NORMAL = 0
    ZE_COMMAND_QUEUE_PRIORITY_PRIORITY_LOW = 1
    ZE_COMMAND_QUEUE_PRIORITY_PRIORITY_HIGH = 2

  ## Command list flags
  ze_command_list_flags_t* {.size: sizeof(cuint).} = enum
    ZE_COMMAND_LIST_FLAG_RELAXED_ORDERING = 0x01
    ZE_COMMAND_LIST_FLAG_MAXIMIZE_THROUGHPUT = 0x02
    ZE_COMMAND_LIST_FLAG_EXPLICIT_ONLY = 0x04

  ## Module format
  ze_module_format_t* {.size: sizeof(cint).} = enum
    ZE_MODULE_FORMAT_IL_SPIRV = 0
    ZE_MODULE_FORMAT_NATIVE = 1

  ## Event pool flags
  ze_event_pool_flags_t* {.size: sizeof(cuint).} = enum
    ZE_EVENT_POOL_FLAG_HOST_VISIBLE = 0x01
    ZE_EVENT_POOL_FLAG_IPC = 0x02
    ZE_EVENT_POOL_FLAG_KERNEL_TIMESTAMP = 0x04
    ZE_EVENT_POOL_FLAG_KERNEL_MAPPED_TIMESTAMP = 0x08

  ## Event scope flags
  ze_event_scope_flags_t* {.size: sizeof(cuint).} = enum
    ZE_EVENT_SCOPE_FLAG_SUBDEVICE = 0x01
    ZE_EVENT_SCOPE_FLAG_DEVICE = 0x02
    ZE_EVENT_SCOPE_FLAG_HOST = 0x04

  ## Fence flags
  ze_fence_flags_t* {.size: sizeof(cuint).} = enum
    ZE_FENCE_FLAG_SIGNALED = 0x01

  ## Structure types
  ze_structure_type_t* {.size: sizeof(cint).} = enum
    ZE_STRUCTURE_TYPE_DRIVER_PROPERTIES = 0x1
    ZE_STRUCTURE_TYPE_DRIVER_IPC_PROPERTIES = 0x2
    ZE_STRUCTURE_TYPE_DEVICE_PROPERTIES = 0x3
    ZE_STRUCTURE_TYPE_DEVICE_COMPUTE_PROPERTIES = 0x4
    ZE_STRUCTURE_TYPE_DEVICE_MODULE_PROPERTIES = 0x5
    ZE_STRUCTURE_TYPE_COMMAND_QUEUE_GROUP_PROPERTIES = 0x6
    ZE_STRUCTURE_TYPE_DEVICE_MEMORY_PROPERTIES = 0x7
    ZE_STRUCTURE_TYPE_DEVICE_MEMORY_ACCESS_PROPERTIES = 0x8
    ZE_STRUCTURE_TYPE_DEVICE_CACHE_PROPERTIES = 0x9
    ZE_STRUCTURE_TYPE_DEVICE_IMAGE_PROPERTIES = 0xa
    ZE_STRUCTURE_TYPE_DEVICE_P2P_PROPERTIES = 0xb
    ZE_STRUCTURE_TYPE_CONTEXT_DESC = 0x10
    ZE_STRUCTURE_TYPE_COMMAND_QUEUE_DESC = 0x11
    ZE_STRUCTURE_TYPE_COMMAND_LIST_DESC = 0x12
    ZE_STRUCTURE_TYPE_EVENT_POOL_DESC = 0x13
    ZE_STRUCTURE_TYPE_EVENT_DESC = 0x14
    ZE_STRUCTURE_TYPE_FENCE_DESC = 0x15
    ZE_STRUCTURE_TYPE_MODULE_DESC = 0x16
    ZE_STRUCTURE_TYPE_MODULE_PROGRAM_EXP_DESC = 0x17
    ZE_STRUCTURE_TYPE_KERNEL_DESC = 0x18
    ZE_STRUCTURE_TYPE_DEVICE_MEM_ALLOC_DESC = 0x19
    ZE_STRUCTURE_TYPE_HOST_MEM_ALLOC_DESC = 0x1a

  ## Group count for kernel dispatch
  ze_group_count_t* = object
    groupCountX*: uint32
    groupCountY*: uint32
    groupCountZ*: uint32

  ## Base descriptor
  ze_base_desc_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer

  ## Device properties
  ze_device_properties_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer
    `type`*: ze_device_type_t
    vendorId*: uint32
    deviceId*: uint32
    flags*: uint32
    subdeviceId*: uint32
    coreClockRate*: uint32
    maxMemAllocSize*: uint64
    maxHardwareContexts*: uint32
    maxCommandQueuePriority*: uint32
    numThreadsPerEU*: uint32
    physicalEUSimdWidth*: uint32
    numEUsPerSubslice*: uint32
    numSubslicesPerSlice*: uint32
    numSlices*: uint32
    timerResolution*: uint64
    timestampValidBits*: uint32
    kernelTimestampValidBits*: uint32
    uuid*: array[16, uint8]
    name*: array[256, char]

  ## Device compute properties
  ze_device_compute_properties_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer
    maxTotalGroupSize*: uint32
    maxGroupSizeX*: uint32
    maxGroupSizeY*: uint32
    maxGroupSizeZ*: uint32
    maxGroupCountX*: uint32
    maxGroupCountY*: uint32
    maxGroupCountZ*: uint32
    maxSharedLocalMemory*: uint32
    numSubGroupSizes*: uint32
    subGroupSizes*: array[8, uint32]

  ## Kernel timestamp data - timestamps in the context's domain
  ze_kernel_timestamp_data_t* = object
    kernelStart*: uint64       ## Kernel execution start timestamp
    kernelEnd*: uint64         ## Kernel execution end timestamp

  ## Kernel timestamp result - contains global and context timestamps
  ze_kernel_timestamp_result_t* = object
    global*: ze_kernel_timestamp_data_t    ## Global timestamps
    context*: ze_kernel_timestamp_data_t   ## Context timestamps

  ## Memory allocation properties
  ze_memory_allocation_properties_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer
    `type`*: ze_memory_type_t
    id*: uint64
    pageSize*: uint64

  ## Memory advice
  ze_memory_advice_t* {.size: sizeof(cint).} = enum
    ZE_MEMORY_ADVICE_SET_READ_MOSTLY = 0
    ZE_MEMORY_ADVICE_CLEAR_READ_MOSTLY = 1
    ZE_MEMORY_ADVICE_SET_PREFERRED_LOCATION = 2
    ZE_MEMORY_ADVICE_CLEAR_PREFERRED_LOCATION = 3
    ZE_MEMORY_ADVICE_SET_NON_ATOMIC_MOSTLY = 4
    ZE_MEMORY_ADVICE_CLEAR_NON_ATOMIC_MOSTLY = 5
    ZE_MEMORY_ADVICE_BIAS_CACHED = 6
    ZE_MEMORY_ADVICE_BIAS_UNCACHED = 7

  ## Device memory allocation flags
  ze_device_mem_alloc_flags_t* {.size: sizeof(cuint).} = enum
    ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_CACHED = 0x01
    ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_UNCACHED = 0x02
    ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_INITIAL_PLACEMENT = 0x04

  ## Host memory allocation flags
  ze_host_mem_alloc_flags_t* {.size: sizeof(cuint).} = enum
    ZE_HOST_MEM_ALLOC_FLAG_BIAS_CACHED = 0x01
    ZE_HOST_MEM_ALLOC_FLAG_BIAS_UNCACHED = 0x02
    ZE_HOST_MEM_ALLOC_FLAG_BIAS_WRITE_COMBINED = 0x04
    ZE_HOST_MEM_ALLOC_FLAG_BIAS_INITIAL_PLACEMENT = 0x08

  ## Device memory allocation descriptor
  ze_device_mem_alloc_desc_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer
    flags*: cuint
    ordinal*: uint32

  ## Host memory allocation descriptor
  ze_host_mem_alloc_desc_t* = object
    stype*: ze_structure_type_t
    pNext*: pointer
    flags*: cuint

# API version alias
const ZE_API_VERSION_CURRENT* = ZE_API_VERSION_1_7

# Null values
const
  ZE_DRIVER_NULL* = ze_driver_handle_t(nil)
  ZE_DEVICE_NULL* = ze_device_handle_t(nil)
  ZE_CONTEXT_NULL* = ze_context_handle_t(nil)
  ZE_MODULE_NULL* = ze_module_handle_t(nil)
  ZE_KERNEL_NULL* = ze_kernel_handle_t(nil)
  ZE_EVENT_POOL_NULL* = ze_event_pool_handle_t(nil)
  ZE_EVENT_NULL* = ze_event_handle_t(nil)
  ZE_FENCE_NULL* = ze_fence_handle_t(nil)

# Equality operators
proc `==`*(a, b: ze_driver_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_device_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_context_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_module_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_kernel_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_event_pool_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_event_handle_t): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: ze_fence_handle_t): bool = cast[pointer](a) == cast[pointer](b)

# String representation
proc `$`*(r: ze_result_t): string =
  case r
  of ZE_RESULT_SUCCESS: "ZE_RESULT_SUCCESS"
  of ZE_RESULT_NOT_READY: "ZE_RESULT_NOT_READY"
  of ZE_RESULT_ERROR_UNINITIALIZED: "ZE_RESULT_ERROR_UNINITIALIZED"
  of ZE_RESULT_ERROR_DEVICE_LOST: "ZE_RESULT_ERROR_DEVICE_LOST"
  of ZE_RESULT_ERROR_OUT_OF_HOST_MEMORY: "ZE_RESULT_ERROR_OUT_OF_HOST_MEMORY"
  of ZE_RESULT_ERROR_OUT_OF_DEVICE_MEMORY: "ZE_RESULT_ERROR_OUT_OF_DEVICE_MEMORY"
  of ZE_RESULT_ERROR_MODULE_BUILD_FAILURE: "ZE_RESULT_ERROR_MODULE_BUILD_FAILURE"
  of ZE_RESULT_ERROR_INVALID_NULL_HANDLE: "ZE_RESULT_ERROR_INVALID_NULL_HANDLE"
  else: "ZE_RESULT_" & $cast[uint32](r).toHex
