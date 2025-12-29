# nim-L0-compute Design Specification

## Overview

Intel Level Zero GPU compute backend for Nim ML framework. Provides low-level Level Zero API bindings for Intel GPUs (Xe architecture).

## Architecture

```
┌─────────────────────────────────────────────┐
│            High-Level API                    │
│  L0Device / L0Context / L0Buffer            │
│  L0Kernel / L0CommandList                   │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│           Mid-Level Wrappers                 │
│  Result types, Resource management          │
│  Error handling, Logging                    │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│            Level Zero API FFI               │
│  libze_loader.so bindings (zeXxx)           │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│           oneAPI Libraries                   │
│  oneMKL / oneDNN / oneCCL                   │
└─────────────────────────────────────────────┘
```

## Key Features of Level Zero

- **Explicit control**: Low-level, explicit API (similar to Vulkan)
- **Command lists**: Batched command submission
- **Immediate command lists**: Direct execution mode
- **Sub-device partitioning**: Split GPU into sub-devices
- **SPIR-V**: Native SPIR-V kernel support
- **Memory residency**: Explicit memory management

## Core Types

### Driver & Device

```nim
type
  L0Driver* = ref object
    handle*: ze_driver_handle_t
    version*: L0ApiVersion
    valid*: bool

  L0ApiVersion* = object
    major*: int
    minor*: int

  L0DeviceId* = distinct uint32

  L0Device* = ref object
    id*: L0DeviceId
    handle*: ze_device_handle_t
    driver*: L0Driver
    info*: L0DeviceInfo
    valid*: bool

  L0DeviceInfo* = object
    name*: string
    deviceType*: L0DeviceType
    vendorId*: uint32
    deviceId*: uint32
    uuid*: array[16, byte]
    # Compute
    numSlices*: int
    numSubslicesPerSlice*: int
    numEUsPerSubslice*: int
    numThreadsPerEU*: int
    physicalEUSimdWidth*: int
    # Memory
    maxMemAllocSize*: uint64
    maxHardwareContexts*: int
    maxCommandQueuePriority*: int
    # Features
    fp16*: bool
    fp64*: bool
    int64Atomics*: bool
    dp4a*: bool
    subgroupSizes*: seq[int]
    maxSubgroupSize*: int

  L0DeviceType* = enum
    ldtGpu
    ldtCpu
    ldtFpga
    ldtMca  # Memory Compute Accelerator
```

### Context

```nim
type
  L0Context* = ref object
    handle*: ze_context_handle_t
    driver*: L0Driver
    devices*: seq[L0Device]
    valid*: bool
```

### Memory Management

```nim
type
  L0Buffer* = ref object
    ptr*: pointer
    context*: L0Context
    device*: L0Device  # nil for host/shared
    sizeBytes*: int
    memoryType*: L0MemoryType
    valid*: bool

  L0MemoryType* = enum
    lmtDevice      # Device-only memory
    lmtHost        # Host memory
    lmtShared      # Shared memory (host+device)

  L0DeviceBuffer* = ref object of L0Buffer
    # Device-only memory

  L0HostBuffer* = ref object of L0Buffer
    # Host memory (accessible by GPU)

  L0SharedBuffer* = ref object of L0Buffer
    # Shared memory
    initialPlacement*: L0MemPlacement

  L0MemPlacement* = enum
    lmpDevice      # Initially on device
    lmpHost        # Initially on host
    lmpSystem      # System decides
```

### Module & Kernel

```nim
type
  L0Module* = ref object
    handle*: ze_module_handle_t
    context*: L0Context
    device*: L0Device
    format*: L0ModuleFormat
    valid*: bool

  L0ModuleFormat* = enum
    lmfIL         # SPIR-V IL
    lmfNative     # Pre-compiled native

  L0ModuleBuildLog* = object
    log*: string

  L0Kernel* = ref object
    handle*: ze_kernel_handle_t
    module*: L0Module
    name*: string
    attributes*: L0KernelAttributes
    valid*: bool

  L0KernelAttributes* = object
    numRegsPerThread*: int
    requiredGroupSizeX*: int
    requiredGroupSizeY*: int
    requiredGroupSizeZ*: int
    maxSubgroupSize*: int
    numSubgroups*: int
    maxNumSubgroups*: int
    localMemSize*: int
    privateMemSize*: int
```

### Command Submission

```nim
type
  L0CommandQueue* = ref object
    handle*: ze_command_queue_handle_t
    context*: L0Context
    device*: L0Device
    ordinal*: uint32
    index*: uint32
    mode*: L0CommandQueueMode
    priority*: L0CommandQueuePriority
    valid*: bool

  L0CommandQueueMode* = enum
    lqmDefault      # Default mode
    lqmSynchronous  # Synchronous execution
    lqmAsynchronous # Asynchronous execution

  L0CommandQueuePriority* = enum
    lqpNormal
    lqpPriorityLow
    lqpPriorityHigh

  L0CommandList* = ref object
    handle*: ze_command_list_handle_t
    context*: L0Context
    device*: L0Device
    isImmediate*: bool
    valid*: bool

  L0Event* = ref object
    handle*: ze_event_handle_t
    pool*: L0EventPool
    index*: uint32
    valid*: bool

  L0EventPool* = ref object
    handle*: ze_event_pool_handle_t
    context*: L0Context
    count*: uint32
    flags*: set[L0EventPoolFlag]
    valid*: bool

  L0EventPoolFlag* = enum
    lepfHostVisible    # Events visible to host
    lepfIPCCapable     # IPC capable
    lepfTimestamp      # Supports timestamps
```

## API Design

### Initialization

```nim
# Driver discovery
proc l0Init*(): NlzResult[void]
proc l0GetDrivers*(): NlzResult[seq[L0Driver]]
proc l0GetDriverVersion*(d: L0Driver): L0ApiVersion

# Device discovery
proc getDevices*(drv: L0Driver): NlzResult[seq[L0Device]]
proc getSubDevices*(dev: L0Device): NlzResult[seq[L0Device]]
proc getDeviceProperties*(dev: L0Device): L0DeviceInfo
```

### Context Operations

```nim
proc newL0Context*(drv: L0Driver,
                   devices: seq[L0Device] = @[]): NlzResult[L0Context]
proc destroy*(ctx: L0Context)

# System memory access
proc getSystemMemoryAccess*(ctx: L0Context,
                            dev: L0Device): set[L0MemAccessCap]
```

### Memory Operations

```nim
# Allocation
proc allocDevice*(ctx: L0Context, dev: L0Device,
                  size: int, alignment: int = 0): NlzResult[L0DeviceBuffer]
proc allocHost*(ctx: L0Context,
                size: int, alignment: int = 0): NlzResult[L0HostBuffer]
proc allocShared*(ctx: L0Context, dev: L0Device, size: int,
                  placement: L0MemPlacement = lmpSystem): NlzResult[L0SharedBuffer]
proc free*(ctx: L0Context, buf: L0Buffer)

# Queries
proc getMemAllocProperties*(ctx: L0Context,
                            ptr: pointer): NlzResult[L0MemAllocProperties]
proc getMemAddressRange*(ctx: L0Context,
                         ptr: pointer): NlzResult[tuple[base: pointer, size: int]]

# IPC
proc getIpcHandle*(ctx: L0Context, buf: L0Buffer): NlzResult[L0IpcMemHandle]
proc openIpcHandle*(ctx: L0Context, dev: L0Device,
                    handle: L0IpcMemHandle): NlzResult[pointer]
proc closeIpcHandle*(ctx: L0Context, ptr: pointer)
```

### Module & Kernel Operations

```nim
# Module creation
proc createModule*(ctx: L0Context, dev: L0Device,
                   spirv: seq[byte],
                   buildFlags: string = ""): NlzResult[tuple[module: L0Module, log: string]]
proc createModuleNative*(ctx: L0Context, dev: L0Device,
                         native: seq[byte]): NlzResult[L0Module]
proc destroy*(mod: L0Module)

# Kernel creation
proc getKernel*(mod: L0Module, name: string): NlzResult[L0Kernel]
proc destroy*(k: L0Kernel)

# Kernel configuration
proc setGroupSize*(k: L0Kernel, x, y, z: uint32): NlzResult[void]
proc suggestGroupSize*(k: L0Kernel, globalX, globalY, globalZ: uint32):
                       NlzResult[tuple[x, y, z: uint32]]
proc setArgumentValue*(k: L0Kernel, index: uint32,
                       size: int, value: pointer): NlzResult[void]
proc setArgumentBuffer*(k: L0Kernel, index: uint32,
                        buf: L0Buffer): NlzResult[void]

# Indirect access
proc setIndirectAccess*(k: L0Kernel,
                        flags: set[L0IndirectAccessFlag]): NlzResult[void]
```

### Command Submission

```nim
# Command queue
proc newCommandQueue*(ctx: L0Context, dev: L0Device,
                      ordinal: uint32 = 0,
                      mode: L0CommandQueueMode = lqmDefault,
                      priority: L0CommandQueuePriority = lqpNormal): NlzResult[L0CommandQueue]
proc destroy*(q: L0CommandQueue)
proc synchronize*(q: L0CommandQueue, timeout: uint64 = high(uint64)): NlzResult[void]

# Command list (regular)
proc newCommandList*(ctx: L0Context, dev: L0Device,
                     ordinal: uint32 = 0): NlzResult[L0CommandList]
proc destroy*(cl: L0CommandList)
proc close*(cl: L0CommandList): NlzResult[void]
proc reset*(cl: L0CommandList): NlzResult[void]

# Immediate command list
proc newImmediateCommandList*(ctx: L0Context, dev: L0Device,
                              ordinal: uint32 = 0,
                              mode: L0CommandQueueMode = lqmDefault): NlzResult[L0CommandList]

# Command encoding
proc appendMemoryCopy*(cl: L0CommandList, dst, src: pointer,
                       size: int, signal: L0Event = nil,
                       waitEvents: seq[L0Event] = @[]): NlzResult[void]
proc appendMemoryFill*(cl: L0CommandList, ptr: pointer,
                       pattern: pointer, patternSize: int,
                       size: int, signal: L0Event = nil): NlzResult[void]
proc appendBarrier*(cl: L0CommandList, signal: L0Event = nil,
                    waitEvents: seq[L0Event] = @[]): NlzResult[void]
proc appendLaunchKernel*(cl: L0CommandList, k: L0Kernel,
                         groupCountX, groupCountY, groupCountZ: uint32,
                         signal: L0Event = nil,
                         waitEvents: seq[L0Event] = @[]): NlzResult[void]

# Execution
proc execute*(q: L0CommandQueue,
              cmdLists: openArray[L0CommandList],
              fence: L0Fence = nil): NlzResult[void]
```

### Event & Synchronization

```nim
# Event pool
proc newEventPool*(ctx: L0Context, count: uint32,
                   flags: set[L0EventPoolFlag] = {}): NlzResult[L0EventPool]
proc destroy*(pool: L0EventPool)

# Events
proc newEvent*(pool: L0EventPool, index: uint32): NlzResult[L0Event]
proc destroy*(e: L0Event)
proc signal*(e: L0Event): NlzResult[void]
proc reset*(e: L0Event): NlzResult[void]
proc queryStatus*(e: L0Event): NlzResult[L0EventStatus]
proc hostSynchronize*(e: L0Event, timeout: uint64 = high(uint64)): NlzResult[void]

# Timestamps
proc getTimestamp*(e: L0Event): NlzResult[tuple[global, context: uint64]]

# Fence
proc newFence*(q: L0CommandQueue): NlzResult[L0Fence]
proc destroy*(f: L0Fence)
proc reset*(f: L0Fence): NlzResult[void]
proc queryStatus*(f: L0Fence): NlzResult[L0FenceStatus]
proc hostSynchronize*(f: L0Fence, timeout: uint64 = high(uint64)): NlzResult[void]
```

## FFI Bindings Required

### Level Zero Loader (libze_loader.so)

```nim
# Initialization
proc zeInit*(flags: ze_init_flags_t): ze_result_t

# Driver
proc zeDriverGet*(pCount: ptr uint32,
                  phDrivers: ptr ze_driver_handle_t): ze_result_t
proc zeDriverGetApiVersion*(hDriver: ze_driver_handle_t,
                            version: ptr ze_api_version_t): ze_result_t
proc zeDriverGetProperties*(hDriver: ze_driver_handle_t,
                            pDriverProperties: ptr ze_driver_properties_t): ze_result_t

# Device
proc zeDeviceGet*(hDriver: ze_driver_handle_t, pCount: ptr uint32,
                  phDevices: ptr ze_device_handle_t): ze_result_t
proc zeDeviceGetProperties*(hDevice: ze_device_handle_t,
                            pDeviceProperties: ptr ze_device_properties_t): ze_result_t
proc zeDeviceGetComputeProperties*(hDevice: ze_device_handle_t,
                                   pComputeProperties: ptr ze_device_compute_properties_t): ze_result_t
proc zeDeviceGetMemoryProperties*(hDevice: ze_device_handle_t,
                                  pCount: ptr uint32,
                                  pMemProperties: ptr ze_device_memory_properties_t): ze_result_t

# Context
proc zeContextCreate*(hDriver: ze_driver_handle_t,
                      desc: ptr ze_context_desc_t,
                      phContext: ptr ze_context_handle_t): ze_result_t
proc zeContextDestroy*(hContext: ze_context_handle_t): ze_result_t

# Memory
proc zeMemAllocDevice*(hContext: ze_context_handle_t,
                       device_desc: ptr ze_device_mem_alloc_desc_t,
                       size: csize_t, alignment: csize_t,
                       hDevice: ze_device_handle_t,
                       pptr: ptr pointer): ze_result_t
proc zeMemAllocHost*(hContext: ze_context_handle_t,
                     host_desc: ptr ze_host_mem_alloc_desc_t,
                     size: csize_t, alignment: csize_t,
                     pptr: ptr pointer): ze_result_t
proc zeMemAllocShared*(hContext: ze_context_handle_t,
                       device_desc: ptr ze_device_mem_alloc_desc_t,
                       host_desc: ptr ze_host_mem_alloc_desc_t,
                       size: csize_t, alignment: csize_t,
                       hDevice: ze_device_handle_t,
                       pptr: ptr pointer): ze_result_t
proc zeMemFree*(hContext: ze_context_handle_t, ptr: pointer): ze_result_t

# Module
proc zeModuleCreate*(hContext: ze_context_handle_t,
                     hDevice: ze_device_handle_t,
                     desc: ptr ze_module_desc_t,
                     phModule: ptr ze_module_handle_t,
                     phBuildLog: ptr ze_module_build_log_handle_t): ze_result_t
proc zeModuleDestroy*(hModule: ze_module_handle_t): ze_result_t

# Kernel
proc zeKernelCreate*(hModule: ze_module_handle_t,
                     desc: ptr ze_kernel_desc_t,
                     phKernel: ptr ze_kernel_handle_t): ze_result_t
proc zeKernelDestroy*(hKernel: ze_kernel_handle_t): ze_result_t
proc zeKernelSetGroupSize*(hKernel: ze_kernel_handle_t,
                           groupSizeX, groupSizeY, groupSizeZ: uint32): ze_result_t
proc zeKernelSetArgumentValue*(hKernel: ze_kernel_handle_t,
                               argIndex: uint32, argSize: csize_t,
                               pArgValue: pointer): ze_result_t

# Command queue
proc zeCommandQueueCreate*(hContext: ze_context_handle_t,
                           hDevice: ze_device_handle_t,
                           desc: ptr ze_command_queue_desc_t,
                           phCommandQueue: ptr ze_command_queue_handle_t): ze_result_t
proc zeCommandQueueDestroy*(hCommandQueue: ze_command_queue_handle_t): ze_result_t
proc zeCommandQueueExecuteCommandLists*(hCommandQueue: ze_command_queue_handle_t,
                                        numCommandLists: uint32,
                                        phCommandLists: ptr ze_command_list_handle_t,
                                        hFence: ze_fence_handle_t): ze_result_t
proc zeCommandQueueSynchronize*(hCommandQueue: ze_command_queue_handle_t,
                                timeout: uint64): ze_result_t

# Command list
proc zeCommandListCreate*(hContext: ze_context_handle_t,
                          hDevice: ze_device_handle_t,
                          desc: ptr ze_command_list_desc_t,
                          phCommandList: ptr ze_command_list_handle_t): ze_result_t
proc zeCommandListCreateImmediate*(hContext: ze_context_handle_t,
                                   hDevice: ze_device_handle_t,
                                   altdesc: ptr ze_command_queue_desc_t,
                                   phCommandList: ptr ze_command_list_handle_t): ze_result_t
proc zeCommandListDestroy*(hCommandList: ze_command_list_handle_t): ze_result_t
proc zeCommandListClose*(hCommandList: ze_command_list_handle_t): ze_result_t
proc zeCommandListReset*(hCommandList: ze_command_list_handle_t): ze_result_t
proc zeCommandListAppendMemoryCopy*(hCommandList: ze_command_list_handle_t,
                                    dstptr, srcptr: pointer,
                                    size: csize_t,
                                    hSignalEvent: ze_event_handle_t,
                                    numWaitEvents: uint32,
                                    phWaitEvents: ptr ze_event_handle_t): ze_result_t
proc zeCommandListAppendLaunchKernel*(hCommandList: ze_command_list_handle_t,
                                      hKernel: ze_kernel_handle_t,
                                      pLaunchFuncArgs: ptr ze_group_count_t,
                                      hSignalEvent: ze_event_handle_t,
                                      numWaitEvents: uint32,
                                      phWaitEvents: ptr ze_event_handle_t): ze_result_t

# Event
proc zeEventPoolCreate*(hContext: ze_context_handle_t,
                        desc: ptr ze_event_pool_desc_t,
                        numDevices: uint32,
                        phDevices: ptr ze_device_handle_t,
                        phEventPool: ptr ze_event_pool_handle_t): ze_result_t
proc zeEventPoolDestroy*(hEventPool: ze_event_pool_handle_t): ze_result_t
proc zeEventCreate*(hEventPool: ze_event_pool_handle_t,
                    desc: ptr ze_event_desc_t,
                    phEvent: ptr ze_event_handle_t): ze_result_t
proc zeEventDestroy*(hEvent: ze_event_handle_t): ze_result_t
proc zeEventHostSynchronize*(hEvent: ze_event_handle_t,
                             timeout: uint64): ze_result_t
```

## Error Handling

```nim
type
  NlzErrorKind* = enum
    # Initialization
    ekNotInitialized
    ekUnavailable
    # Device
    ekDeviceLost
    ekInvalidDevice
    ekOutOfDeviceMemory
    ekOutOfHostMemory
    # Module
    ekModuleBuildFailure
    ekInvalidNativeBinary
    ekInvalidSPIRV
    # Synchronization
    ekNotReady
    ekTimeout
    # General
    ekInvalidArgument
    ekInvalidEnumeration
    ekUnsupportedVersion
    ekUnknown

  NlzError* = object
    kind*: NlzErrorKind
    message*: string
    zeResult*: ze_result_t

  NlzResult*[T] = object
    case isOk*: bool
    of true:
      value*: T
    of false:
      error*: NlzError
```

## File Structure

```
nim-L0-compute/
├── src/nim_L0_compute/
│   ├── nim_L0_compute.nim      # Main entry, re-exports
│   ├── ffi/
│   │   ├── level_zero.nim      # Level Zero bindings
│   │   └── types.nim           # C types
│   ├── driver.nim              # L0Driver
│   ├── device.nim              # L0Device
│   ├── context.nim             # L0Context
│   ├── buffer.nim              # L0Buffer variants
│   ├── module.nim              # L0Module
│   ├── kernel.nim              # L0Kernel
│   ├── command_queue.nim       # L0CommandQueue
│   ├── command_list.nim        # L0CommandList
│   ├── event.nim               # L0Event, L0EventPool
│   ├── fence.nim               # L0Fence
│   ├── errors.nim              # Error types
│   └── utils.nim               # Utilities
├── tests/
│   ├── test_all.nim
│   ├── test_driver.nim
│   ├── test_device.nim
│   ├── test_memory.nim
│   ├── test_kernel.nim
│   └── test_command.nim
├── specs/
│   ├── design.md               # This file
│   ├── tasks.md                # Implementation tasks
│   └── ffi.md                  # FFI details
└── nim_L0_compute.nimble
```

## Dependencies

- oneAPI Level Zero 1.0+
- Optional: oneMKL, oneDNN, oneCCL

## Platform Support

- Linux (primary)
- Windows (secondary)
- Intel Xe GPU (Arc, Data Center GPU Max)
- Intel integrated GPUs (Gen 9+)
