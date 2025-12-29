# nim-L0-compute Implementation Tasks

## Version Strategy

- `v0.0.x`: Development versions (incremental feature additions)
- `v0.1.0`: Production-ready release

## v0.0.1 - FFI Types & Error Handling

### Tasks

- [ ] Create `src/nim_L0_compute/ffi/types.nim`
  - [ ] Define `ze_driver_handle_t` opaque type
  - [ ] Define `ze_device_handle_t` opaque type
  - [ ] Define `ze_context_handle_t` opaque type
  - [ ] Define `ze_command_queue_handle_t` opaque type
  - [ ] Define `ze_command_list_handle_t` opaque type
  - [ ] Define `ze_module_handle_t` opaque type
  - [ ] Define `ze_kernel_handle_t` opaque type
  - [ ] Define `ze_event_handle_t` opaque type
  - [ ] Define `ze_event_pool_handle_t` opaque type
  - [ ] Define `ze_fence_handle_t` opaque type
  - [ ] Define `ze_result_t` enum with all L0 error codes
  - [ ] Define `ze_init_flags_t`
  - [ ] Define `ze_api_version_t`
  - [ ] Define descriptor structures

- [ ] Create `src/nim_L0_compute/errors.nim`
  - [ ] Define `NlzErrorKind` enum
  - [ ] Define `NlzError` object
  - [ ] Define `NlzResult[T]` Result type
  - [ ] Implement converters and utilities

- [ ] Create `tests/test_types.nim`
- [ ] Create `src/nim_L0_compute.nim` (main entry)

### Acceptance Criteria

- All types compile without errors
- Error handling works correctly

---

## v0.0.2 - FFI Bindings (Driver & Device)

### Tasks

- [ ] Create `src/nim_L0_compute/ffi/level_zero.nim`
  - [ ] Bind `zeInit`
  - [ ] Bind `zeDriverGet`
  - [ ] Bind `zeDriverGetApiVersion`
  - [ ] Bind `zeDriverGetProperties`
  - [ ] Bind `zeDeviceGet`
  - [ ] Bind `zeDeviceGetProperties`
  - [ ] Bind `zeDeviceGetComputeProperties`
  - [ ] Bind `zeDeviceGetMemoryProperties`
  - [ ] Bind `zeDeviceGetSubDevices`

- [ ] Create `src/nim_L0_compute/driver.nim`
  - [ ] Define `L0Driver` ref object
  - [ ] Define `L0ApiVersion` object
  - [ ] Implement `l0Init()`
  - [ ] Implement `l0GetDrivers()`
  - [ ] Implement `l0GetDriverVersion()`

- [ ] Create `src/nim_L0_compute/device.nim`
  - [ ] Define `L0Device` ref object
  - [ ] Define `L0DeviceInfo` object
  - [ ] Define `L0DeviceType` enum
  - [ ] Implement `getDevices(driver)`
  - [ ] Implement `getSubDevices(device)`
  - [ ] Implement property queries

- [ ] Create `tests/test_driver.nim`
- [ ] Create `tests/test_device.nim`

### Acceptance Criteria

- FFI bindings work on Linux with Level Zero installed
- Driver and device enumeration works

---

## v0.0.3 - Context & Memory Management

### Tasks

- [ ] Add to `ffi/level_zero.nim`
  - [ ] Bind `zeContextCreate`
  - [ ] Bind `zeContextDestroy`
  - [ ] Bind `zeMemAllocDevice`
  - [ ] Bind `zeMemAllocHost`
  - [ ] Bind `zeMemAllocShared`
  - [ ] Bind `zeMemFree`
  - [ ] Bind `zeMemGetAllocProperties`
  - [ ] Bind `zeMemGetAddressRange`

- [ ] Create `src/nim_L0_compute/context.nim`
  - [ ] Define `L0Context` ref object
  - [ ] Implement `newL0Context(driver, devices)`
  - [ ] Implement `destroy(context)`

- [ ] Create `src/nim_L0_compute/buffer.nim`
  - [ ] Define `L0Buffer` ref object
  - [ ] Define `L0MemoryType` enum
  - [ ] Define `L0DeviceBuffer`, `L0HostBuffer`, `L0SharedBuffer`
  - [ ] Implement `allocDevice`, `allocHost`, `allocShared`
  - [ ] Implement `free`
  - [ ] Implement memory property queries

- [ ] Create `tests/test_context.nim`
- [ ] Create `tests/test_memory.nim`

### Acceptance Criteria

- Context creation works
- All memory allocation types work

---

## v0.0.4 - Module & Kernel Management

### Tasks

- [ ] Add to `ffi/level_zero.nim`
  - [ ] Bind `zeModuleCreate`
  - [ ] Bind `zeModuleDestroy`
  - [ ] Bind `zeModuleBuildLogGetString`
  - [ ] Bind `zeModuleBuildLogDestroy`
  - [ ] Bind `zeKernelCreate`
  - [ ] Bind `zeKernelDestroy`
  - [ ] Bind `zeKernelSetGroupSize`
  - [ ] Bind `zeKernelSuggestGroupSize`
  - [ ] Bind `zeKernelSetArgumentValue`
  - [ ] Bind `zeKernelGetProperties`

- [ ] Create `src/nim_L0_compute/module.nim`
  - [ ] Define `L0Module` ref object
  - [ ] Define `L0ModuleFormat` enum
  - [ ] Define `L0ModuleBuildLog`
  - [ ] Implement `createModule(ctx, dev, spirv, buildFlags)`
  - [ ] Implement `createModuleNative`
  - [ ] Implement `destroy`

- [ ] Create `src/nim_L0_compute/kernel.nim`
  - [ ] Define `L0Kernel` ref object
  - [ ] Define `L0KernelAttributes`
  - [ ] Implement `getKernel(module, name)`
  - [ ] Implement `destroy`
  - [ ] Implement `setGroupSize`, `suggestGroupSize`
  - [ ] Implement `setArgumentValue`, `setArgumentBuffer`

- [ ] Create `tests/test_module.nim`
- [ ] Create `tests/test_kernel.nim`

### Acceptance Criteria

- SPIR-V modules load correctly
- Build errors reported in log
- Kernel configuration works

---

## v0.0.5 - Command Queue & List

### Tasks

- [ ] Add to `ffi/level_zero.nim`
  - [ ] Bind `zeCommandQueueCreate`
  - [ ] Bind `zeCommandQueueDestroy`
  - [ ] Bind `zeCommandQueueExecuteCommandLists`
  - [ ] Bind `zeCommandQueueSynchronize`
  - [ ] Bind `zeCommandListCreate`
  - [ ] Bind `zeCommandListCreateImmediate`
  - [ ] Bind `zeCommandListDestroy`
  - [ ] Bind `zeCommandListClose`
  - [ ] Bind `zeCommandListReset`
  - [ ] Bind `zeCommandListAppendMemoryCopy`
  - [ ] Bind `zeCommandListAppendMemoryFill`
  - [ ] Bind `zeCommandListAppendBarrier`
  - [ ] Bind `zeCommandListAppendLaunchKernel`

- [ ] Create `src/nim_L0_compute/command_queue.nim`
  - [ ] Define `L0CommandQueue` ref object
  - [ ] Define `L0CommandQueueMode`, `L0CommandQueuePriority`
  - [ ] Implement queue operations

- [ ] Create `src/nim_L0_compute/command_list.nim`
  - [ ] Define `L0CommandList` ref object
  - [ ] Implement regular and immediate command lists
  - [ ] Implement all append* commands

- [ ] Create `tests/test_command.nim`

### Acceptance Criteria

- Regular and immediate command lists work
- Memory operations work
- Kernel launch works

---

## v0.0.6 - Event & Fence Synchronization

### Tasks

- [ ] Add to `ffi/level_zero.nim`
  - [ ] Bind `zeEventPoolCreate`
  - [ ] Bind `zeEventPoolDestroy`
  - [ ] Bind `zeEventCreate`
  - [ ] Bind `zeEventDestroy`
  - [ ] Bind `zeEventHostSignal`
  - [ ] Bind `zeEventHostReset`
  - [ ] Bind `zeEventQueryStatus`
  - [ ] Bind `zeEventHostSynchronize`
  - [ ] Bind `zeEventQueryKernelTimestamp`
  - [ ] Bind `zeFenceCreate`
  - [ ] Bind `zeFenceDestroy`
  - [ ] Bind `zeFenceReset`
  - [ ] Bind `zeFenceQueryStatus`
  - [ ] Bind `zeFenceHostSynchronize`

- [ ] Create `src/nim_L0_compute/event.nim`
  - [ ] Define `L0Event`, `L0EventPool`
  - [ ] Define `L0EventPoolFlag`, `L0EventStatus`
  - [ ] Implement event operations
  - [ ] Implement timestamp queries

- [ ] Create `src/nim_L0_compute/fence.nim`
  - [ ] Define `L0Fence`, `L0FenceStatus`
  - [ ] Implement fence operations

- [ ] Create `tests/test_event.nim`
- [ ] Create `tests/test_fence.nim`

### Acceptance Criteria

- Event synchronization works
- Timestamps accurate
- Fence synchronization works

---

## v0.0.7 - Integration Tests & Polish

### Tasks

- [ ] Create `tests/test_all.nim`
- [ ] Create integration tests
  - [ ] Vector addition with SPIR-V
  - [ ] Matrix multiplication
  - [ ] Multi-queue pipeline

- [ ] Documentation
- [ ] Performance benchmarks

### Acceptance Criteria

- All tests pass with 100% coverage

---

## v0.1.0 - Production Release

### Tasks

- [ ] Final review and testing
- [ ] Update version to 0.1.0
- [ ] Tag release

### Acceptance Criteria

- All tests pass
- Works on Intel Xe GPUs
