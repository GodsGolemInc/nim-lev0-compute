## nim-L0-compute Test Suite

import unittest
import strutils
import ../src/nim_L0_compute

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

echo "nim-L0-compute v0.0.1 - All tests passed!"
