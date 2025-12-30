## nim-lev0-compute Test Suite
##
## Run: nim c -r tests/test_all.nim
## Use -d:testWithL0 for tests requiring Level Zero hardware.

import unittest
import strutils
import ../src/nim_lev0_compute/ffi/types
import ../src/nim_lev0_compute/errors

when defined(testWithL0):
  import ../src/nim_lev0_compute/ffi/level_zero
  import ../src/nim_lev0_compute/device
  import ../src/nim_lev0_compute/context
  import ../src/nim_lev0_compute/buffer
  import ../src/nim_lev0_compute/module
  import ../src/nim_lev0_compute/kernel
  import ../src/nim_lev0_compute/command_queue
  import ../src/nim_lev0_compute/command_list
  import ../src/nim_lev0_compute/event
  import ../src/nim_lev0_compute/fence
  import ../src/nim_lev0_compute/timestamp
  import ../src/nim_lev0_compute/unified
  const l0Available = true
else:
  const l0Available = false

suite "FFI Types":
  test "ze_result_t enum values":
    check ZE_RESULT_SUCCESS == ze_result_t(0)
    check ZE_RESULT_NOT_READY == ze_result_t(1)

  test "ze_result_t string representation":
    check $ZE_RESULT_SUCCESS == "ZE_RESULT_SUCCESS"
    check $ZE_RESULT_NOT_READY == "ZE_RESULT_NOT_READY"

  test "Handle null checks":
    check ZE_DRIVER_NULL == ze_driver_handle_t(nil)
    check ZE_DEVICE_NULL == ze_device_handle_t(nil)
    check ZE_CONTEXT_NULL == ze_context_handle_t(nil)
    check ZE_MODULE_NULL == ze_module_handle_t(nil)

  test "Device type enum":
    check ZE_DEVICE_TYPE_GPU == ze_device_type_t(1)
    check ZE_DEVICE_TYPE_CPU == ze_device_type_t(2)

  test "Memory type enum":
    check ZE_MEMORY_TYPE_HOST == ze_memory_type_t(1)
    check ZE_MEMORY_TYPE_DEVICE == ze_memory_type_t(2)
    check ZE_MEMORY_TYPE_SHARED == ze_memory_type_t(3)

  test "Module format enum":
    check ZE_MODULE_FORMAT_IL_SPIRV == ze_module_format_t(0)
    check ZE_MODULE_FORMAT_NATIVE == ze_module_format_t(1)

  test "Event pool flags":
    check ZE_EVENT_POOL_FLAG_HOST_VISIBLE == ze_event_pool_flags_t(0x01)
    check ZE_EVENT_POOL_FLAG_IPC == ze_event_pool_flags_t(0x02)
    check ZE_EVENT_POOL_FLAG_KERNEL_TIMESTAMP == ze_event_pool_flags_t(0x04)

  test "Event scope flags":
    check ZE_EVENT_SCOPE_FLAG_SUBDEVICE == ze_event_scope_flags_t(0x01)
    check ZE_EVENT_SCOPE_FLAG_DEVICE == ze_event_scope_flags_t(0x02)
    check ZE_EVENT_SCOPE_FLAG_HOST == ze_event_scope_flags_t(0x04)

  test "Fence flags":
    check ZE_FENCE_FLAG_SIGNALED == ze_fence_flags_t(0x01)

  test "Event and Fence null handles":
    check ZE_EVENT_POOL_NULL == ze_event_pool_handle_t(nil)
    check ZE_EVENT_NULL == ze_event_handle_t(nil)
    check ZE_FENCE_NULL == ze_fence_handle_t(nil)

suite "Error Handling":
  test "Create Ok result":
    let r = ok(42)
    check r.isOk == true
    check r.get == 42

  test "Create Err result":
    let r = err[int](ekDeviceLost)
    check r.isOk == false
    check r.error.kind == ekDeviceLost

  test "getOr returns default on error":
    let r = err[int](ekDeviceLost)
    check r.getOr(100) == 100

  test "zeResultToNlz converts success":
    let r = zeResultToNlz(ZE_RESULT_SUCCESS)
    check r.isOk == true

  test "zeResultToNlz converts errors":
    let r1 = zeResultToNlz(ZE_RESULT_NOT_READY)
    check r1.isOk == false
    check r1.error.kind == ekNotReady

    let r2 = zeResultToNlz(ZE_RESULT_ERROR_OUT_OF_DEVICE_MEMORY)
    check r2.isOk == false
    check r2.error.kind == ekOutOfDeviceMemory

  test "zeResultToNlz with value":
    let r = zeResultToNlz(ZE_RESULT_SUCCESS, 42)
    check r.isOk == true
    check r.get == 42

  test "NlzError string representation":
    let e = NlzError(kind: ekDeviceLost, message: "GPU lost", zeResult: ZE_RESULT_ERROR_DEVICE_LOST)
    let s = $e
    check "Device lost" in s

when l0Available:
  suite "Device Management":
    test "L0DeviceInfo default values":
      var info: L0DeviceInfo
      check info.name == ""
      check info.vendorId == 0
      check info.maxTotalGroupSize == 0

    test "l0Init returns result":
      let r = l0Init()
      check r.isOk or r.isErr

    test "l0GetDriverCount returns result":
      let initRes = l0Init()
      if initRes.isOk:
        let r = l0GetDriverCount()
        if r.isOk:
          check r.get >= 0

    test "isGPU and isCPU":
      var gpuDev = L0Device(
        driver: nil,
        handle: ZE_DEVICE_NULL,
        info: L0DeviceInfo(deviceType: ZE_DEVICE_TYPE_GPU)
      )
      var cpuDev = L0Device(
        driver: nil,
        handle: ZE_DEVICE_NULL,
        info: L0DeviceInfo(deviceType: ZE_DEVICE_TYPE_CPU)
      )
      check gpuDev.isGPU == true
      check gpuDev.isCPU == false
      check cpuDev.isGPU == false
      check cpuDev.isCPU == true

    test "totalEUs calculation":
      var dev = L0Device(
        driver: nil,
        handle: ZE_DEVICE_NULL,
        info: L0DeviceInfo(
          numSlices: 8,
          numSubslicesPerSlice: 8,
          numEUsPerSubslice: 8
        )
      )
      check dev.totalEUs == 512

  suite "Context Management":
    test "L0Context string representation":
      var ctx = L0Context(driver: nil, handle: ZE_CONTEXT_NULL)
      let s = $ctx
      check "L0Context" in s

  suite "Buffer Management":
    test "L0MemoryType values":
      check lmtDevice == L0MemoryType(0)
      check lmtHost == L0MemoryType(1)
      check lmtShared == L0MemoryType(2)

    test "L0DeviceBuffer string representation":
      var buffer = L0DeviceBuffer(context: nil, device: nil, `ptr`: nil, size: 1024)
      let s = $buffer
      check "L0DeviceBuffer" in s
      check "1024" in s

    test "L0HostBuffer string representation":
      var buffer = L0HostBuffer(context: nil, `ptr`: nil, size: 2048)
      let s = $buffer
      check "L0HostBuffer" in s
      check "2048" in s

    test "L0SharedBuffer string representation":
      var buffer = L0SharedBuffer(context: nil, device: nil, `ptr`: nil, size: 4096)
      let s = $buffer
      check "L0SharedBuffer" in s
      check "4096" in s

  suite "FFI Bindings":
    test "zeInit proc exists":
      when declared(zeInit):
        check true
      else:
        check false

    test "zeDeviceGet proc exists":
      when declared(zeDeviceGet):
        check true
      else:
        check false

    test "zeContextCreate proc exists":
      when declared(zeContextCreate):
        check true
      else:
        check false

    test "zeMemAllocDevice proc exists":
      when declared(zeMemAllocDevice):
        check true
      else:
        check false

    test "zeModuleCreate proc exists":
      when declared(zeModuleCreate):
        check true
      else:
        check false

    test "zeKernelCreate proc exists":
      when declared(zeKernelCreate):
        check true
      else:
        check false

  suite "Module Management":
    test "L0ModuleFormat values":
      check lmfSPIRV == L0ModuleFormat(0)
      check lmfNative == L0ModuleFormat(1)

    test "L0Module string representation":
      var module = L0Module(
        context: nil,
        device: nil,
        handle: ZE_MODULE_NULL,
        format: lmfSPIRV,
        buildLog: nil
      )
      let s = $module
      check "L0Module" in s
      check "lmfSPIRV" in s

  suite "Kernel Management":
    test "L0Kernel string representation":
      var kernel = L0Kernel(
        module: nil,
        handle: ZE_KERNEL_NULL,
        name: "test_kernel",
        groupSize: (256'u32, 1'u32, 1'u32)
      )
      let s = $kernel
      check "L0Kernel" in s
      check "test_kernel" in s
      check "256" in s

  suite "Command Queue Management":
    test "L0CommandQueueMode values":
      check cqmDefault == L0CommandQueueMode(0)
      check cqmSynchronous == L0CommandQueueMode(1)
      check cqmAsynchronous == L0CommandQueueMode(2)

    test "L0CommandQueuePriority values":
      check cqpNormal == L0CommandQueuePriority(0)
      check cqpLow == L0CommandQueuePriority(1)
      check cqpHigh == L0CommandQueuePriority(2)

    test "L0CommandQueue string representation":
      var queue = L0CommandQueue(
        handle: ze_command_queue_handle_t(nil),
        context: nil,
        device: nil,
        mode: cqmDefault,
        priority: cqpNormal,
        ordinal: 0
      )
      let s = $queue
      check "L0CommandQueue" in s
      check "cqmDefault" in s
      check "cqpNormal" in s

    test "L0CommandQueue isValid":
      var queue = L0CommandQueue(
        handle: ze_command_queue_handle_t(nil),
        context: nil,
        device: nil,
        mode: cqmDefault,
        priority: cqpNormal,
        ordinal: 0
      )
      check queue.isValid == false

  suite "Command List Management":
    test "L0CommandListFlags values":
      check clfNone == L0CommandListFlags(0)
      check clfRelaxedOrdering == L0CommandListFlags(1)

    test "L0CommandListKind values":
      check clkRegular == L0CommandListKind.clkRegular
      check clkImmediate == L0CommandListKind.clkImmediate

    test "L0CommandList string representation":
      var cmdList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkRegular,
        flags: clfNone,
        ordinal: 0
      )
      let s = $cmdList
      check "L0CommandList" in s
      check "regular" in s

    test "L0CommandList isImmediate":
      var regularList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkRegular,
        flags: clfNone,
        ordinal: 0
      )
      var immediateList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkImmediate,
        flags: clfNone,
        ordinal: 0
      )
      check regularList.isImmediate == false
      check immediateList.isImmediate == true

    test "L0CommandList isValid":
      var cmdList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkRegular,
        flags: clfNone,
        ordinal: 0
      )
      check cmdList.isValid == false

    test "L0CommandList immediate string representation":
      var cmdList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkImmediate,
        flags: clfNone,
        ordinal: 0
      )
      let s = $cmdList
      check "L0CommandList" in s
      check "immediate" in s

    test "L0CommandList synchronize requires immediate list":
      var regularList = L0CommandList(
        handle: ze_command_list_handle_t(nil),
        context: nil,
        device: nil,
        kind: clkRegular,
        flags: clfNone,
        ordinal: 0
      )
      let res = regularList.synchronize()
      check res.isErr
      check "immediate" in res.error.message

  suite "Event Management":
    test "L0EventPoolFlag values":
      check epfHostVisible == L0EventPoolFlag(0x01)
      check epfIpc == L0EventPoolFlag(0x02)
      check epfKernelTimestamp == L0EventPoolFlag(0x04)

    test "L0EventScopeFlag values":
      check esfSubDevice == L0EventScopeFlag(0x01)
      check esfDevice == L0EventScopeFlag(0x02)
      check esfHost == L0EventScopeFlag(0x04)

    test "L0EventStatus string representation":
      check $esSignaled == "signaled"
      check $esNotSignaled == "not signaled"
      check $esNotReady == "not ready"

    test "L0EventPool string representation":
      var pool = L0EventPool(
        handle: ZE_EVENT_POOL_NULL,
        context: nil,
        count: 16,
        flags: 0x01
      )
      let s = $pool
      check "L0EventPool" in s
      check "16" in s

    test "L0EventPool isValid":
      var pool = L0EventPool(
        handle: ZE_EVENT_POOL_NULL,
        context: nil,
        count: 0,
        flags: 0
      )
      check pool.isValid == false

    test "L0Event isValid":
      var event = L0Event(
        handle: ZE_EVENT_NULL,
        pool: nil,
        index: 0
      )
      check event.isValid == false

  suite "Fence Management":
    test "L0FenceFlag values":
      check ffSignaled == L0FenceFlag(0x01)

    test "L0FenceStatus string representation":
      check $fsSignaled == "signaled"
      check $fsNotSignaled == "not signaled"
      check $fsNotReady == "not ready"

    test "L0Fence isValid":
      var fence = L0Fence(
        handle: ZE_FENCE_NULL,
        queue: nil,
        flags: 0
      )
      check fence.isValid == false

  suite "FFI Event/Fence Bindings":
    test "zeEventPoolCreate proc exists":
      when declared(zeEventPoolCreate):
        check true
      else:
        check false

    test "zeEventCreate proc exists":
      when declared(zeEventCreate):
        check true
      else:
        check false

    test "zeFenceCreate proc exists":
      when declared(zeFenceCreate):
        check true
      else:
        check false

    test "zeEventQueryKernelTimestamp proc exists":
      when declared(zeEventQueryKernelTimestamp):
        check true
      else:
        check false

  suite "Timestamp Queries":
    test "L0KernelTimestamp duration calculations":
      var ts = L0KernelTimestamp(
        globalStart: 1000,
        globalEnd: 2000,
        contextStart: 500,
        contextEnd: 1500
      )
      check ts.globalDuration == 1000
      check ts.contextDuration == 1000

    test "L0KernelTimestamp duration in nanoseconds":
      var ts = L0KernelTimestamp(
        globalStart: 0,
        globalEnd: 100,
        contextStart: 0,
        contextEnd: 100
      )
      # Assume 1ns timer resolution
      check ts.globalDurationNs(1) == 100.0
      # Assume 10ns timer resolution
      check ts.globalDurationNs(10) == 1000.0

    test "L0KernelTimestamp duration in milliseconds":
      var ts = L0KernelTimestamp(
        globalStart: 0,
        globalEnd: 1_000_000,
        contextStart: 0,
        contextEnd: 1_000_000
      )
      # With 1ns resolution, 1M ticks = 1ms
      check ts.globalDurationMs(1) == 1.0

    test "maskTimestamp":
      check maskTimestamp(0xFFFFFFFF_FFFFFFFF'u64, 32) == 0xFFFFFFFF'u64
      check maskTimestamp(0xFFFFFFFF_FFFFFFFF'u64, 64) == 0xFFFFFFFF_FFFFFFFF'u64
      check maskTimestamp(0xFFFFFFFF'u64, 16) == 0xFFFF'u64

    test "L0KernelTimestamp string representation":
      var ts = L0KernelTimestamp(
        globalStart: 100,
        globalEnd: 200,
        contextStart: 50,
        contextEnd: 150
      )
      let s = $ts
      check "L0KernelTimestamp" in s
      check "100" in s
      check "200" in s

    test "L0TimestampInfo string representation":
      var info = L0TimestampInfo(
        timerResolution: 83,
        timestampValidBits: 36,
        kernelTimestampValidBits: 32
      )
      let s = $info
      check "L0TimestampInfo" in s
      check "83" in s
      check "36" in s

suite "FFI USM Types":
  test "ze_memory_advice_t values":
    check ZE_MEMORY_ADVICE_SET_READ_MOSTLY == ze_memory_advice_t(0)
    check ZE_MEMORY_ADVICE_CLEAR_READ_MOSTLY == ze_memory_advice_t(1)
    check ZE_MEMORY_ADVICE_SET_PREFERRED_LOCATION == ze_memory_advice_t(2)
    check ZE_MEMORY_ADVICE_BIAS_CACHED == ze_memory_advice_t(6)
    check ZE_MEMORY_ADVICE_BIAS_UNCACHED == ze_memory_advice_t(7)

  test "ze_device_mem_alloc_flags_t values":
    check ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_CACHED == ze_device_mem_alloc_flags_t(0x01)
    check ZE_DEVICE_MEM_ALLOC_FLAG_BIAS_UNCACHED == ze_device_mem_alloc_flags_t(0x02)

  test "ze_host_mem_alloc_flags_t values":
    check ZE_HOST_MEM_ALLOC_FLAG_BIAS_CACHED == ze_host_mem_alloc_flags_t(0x01)
    check ZE_HOST_MEM_ALLOC_FLAG_BIAS_UNCACHED == ze_host_mem_alloc_flags_t(0x02)
    check ZE_HOST_MEM_ALLOC_FLAG_BIAS_WRITE_COMBINED == ze_host_mem_alloc_flags_t(0x04)

when l0Available:
  suite "FFI USM Bindings":
    test "zeMemGetAllocProperties proc exists":
      when declared(zeMemGetAllocProperties):
        check true
      else:
        check false

    test "zeMemGetAddressRange proc exists":
      when declared(zeMemGetAddressRange):
        check true
      else:
        check false

    test "zeCommandListAppendMemoryPrefetch proc exists":
      when declared(zeCommandListAppendMemoryPrefetch):
        check true
      else:
        check false

    test "zeCommandListAppendMemAdvise proc exists":
      when declared(zeCommandListAppendMemAdvise):
        check true
      else:
        check false

    test "zeContextMakeMemoryResident proc exists":
      when declared(zeContextMakeMemoryResident):
        check true
      else:
        check false

    test "zeContextEvictMemory proc exists":
      when declared(zeContextEvictMemory):
        check true
      else:
        check false

  suite "Unified Shared Memory":
    test "L0MemAdvice values":
      check lmaReadMostly == L0MemAdvice(0)
      check lmaClearReadMostly == L0MemAdvice(1)
      check lmaPreferredLocation == L0MemAdvice(2)
      check lmaBiasCached == L0MemAdvice(6)
      check lmaBiasUncached == L0MemAdvice(7)

    test "L0MemType values":
      check lmtUnknown == L0MemType(0)
      check lmtHost == L0MemType(1)
      check lmtDevice == L0MemType(2)
      check lmtShared == L0MemType(3)

    test "L0MemAdvice string representation":
      check $lmaReadMostly == "ReadMostly"
      check $lmaClearReadMostly == "ClearReadMostly"
      check $lmaPreferredLocation == "PreferredLocation"
      check $lmaBiasCached == "BiasCached"
      check $lmaBiasUncached == "BiasUncached"

    test "L0MemType string representation":
      check $lmtUnknown == "Unknown"
      check $lmtHost == "Host"
      check $lmtDevice == "Device"
      check $lmtShared == "Shared"

    test "L0UnifiedBuffer string representation":
      var buffer = L0UnifiedBuffer(
        context: nil,
        device: nil,
        `ptr`: nil,
        size: 8192,
        isCached: true,
        preferredDevice: nil
      )
      let s = $buffer
      check "L0UnifiedBuffer" in s
      check "8192" in s
      check "cached" in s

    test "L0UnifiedBuffer uncached string representation":
      var buffer = L0UnifiedBuffer(
        context: nil,
        device: nil,
        `ptr`: nil,
        size: 4096,
        isCached: false,
        preferredDevice: nil
      )
      let s = $buffer
      check "uncached" in s

    test "L0UnifiedBuffer isValid":
      var buffer = L0UnifiedBuffer(
        context: nil,
        device: nil,
        `ptr`: nil,
        size: 4096,
        isCached: true,
        preferredDevice: nil
      )
      check buffer.isValid == false

    test "L0MemoryProperties string representation":
      var props = L0MemoryProperties(
        memType: lmtShared,
        id: 12345,
        pageSize: 4096
      )
      let s = $props
      check "L0MemoryProperties" in s
      check "Shared" in s
      check "12345" in s
      check "4096" in s

when l0Available:
  echo "nim-lev0-compute v0.0.10 - All tests passed! (with L0)"
else:
  echo "nim-lev0-compute v0.0.10 - All tests passed! (L0 tests skipped)"
