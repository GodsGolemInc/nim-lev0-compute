## Intel Level Zero Device Management
##
## High-level API for Intel GPU device discovery and management.

import ffi/types
import ffi/level_zero
import errors

type
  L0DeviceInfo* = object
    deviceType*: ze_device_type_t
    vendorId*: uint32
    deviceId*: uint32
    name*: string
    uuid*: array[16, uint8]
    numSlices*: uint32
    numSubslicesPerSlice*: uint32
    numEUsPerSubslice*: uint32
    numThreadsPerEU*: uint32
    physicalEUSimdWidth*: uint32
    coreClockRate*: uint32  # MHz
    maxMemAllocSize*: uint64
    maxHardwareContexts*: uint32
    maxCommandQueuePriority*: uint32
    # Compute properties
    maxTotalGroupSize*: uint32
    maxGroupSizeX*: uint32
    maxGroupSizeY*: uint32
    maxGroupSizeZ*: uint32
    maxGroupCountX*: uint32
    maxGroupCountY*: uint32
    maxGroupCountZ*: uint32
    maxSharedLocalMemory*: uint32
    numSubGroupSizes*: uint32
    subGroupSizes*: seq[uint32]

  L0Driver* = ref object
    handle*: ze_driver_handle_t
    version*: ze_api_version_t

  L0Device* = ref object
    driver*: L0Driver
    handle*: ze_device_handle_t
    info*: L0DeviceInfo

var l0Initialized = false

proc l0Init*(): NlzResult[void] =
  ## Initialize Level Zero.
  if l0Initialized:
    return ok()

  let res = zeInit(0)
  if res != ZE_RESULT_SUCCESS:
    return err[void](ekNotInitialized, "zeInit failed: " & $res, zeResult = res)

  l0Initialized = true
  ok()

proc l0GetDriverCount*(): NlzResult[int] =
  ## Get number of Level Zero drivers.
  let initRes = l0Init()
  if initRes.isErr:
    return err[int](initRes.error)

  var count: uint32 = 0
  let res = zeDriverGet(addr count, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[int](ekUnknown, "zeDriverGet count failed: " & $res, zeResult = res)
  ok(int(count))

proc l0GetDrivers*(): NlzResult[seq[L0Driver]] =
  ## Get all Level Zero drivers.
  let countRes = l0GetDriverCount()
  if countRes.isErr:
    return err[seq[L0Driver]](countRes.error)

  let count = uint32(countRes.get)
  if count == 0:
    return ok(newSeq[L0Driver]())

  var handles = newSeq[ze_driver_handle_t](count)
  var c = count
  let res = zeDriverGet(addr c, addr handles[0])
  if res != ZE_RESULT_SUCCESS:
    return err[seq[L0Driver]](ekUnknown, "zeDriverGet failed: " & $res, zeResult = res)

  var drivers: seq[L0Driver] = @[]
  for h in handles:
    var version: ze_api_version_t
    discard zeDriverGetApiVersion(h, addr version)
    drivers.add(L0Driver(handle: h, version: version))

  ok(drivers)

proc getDeviceInfo(device: ze_device_handle_t): NlzResult[L0DeviceInfo] =
  ## Query device properties.
  var info: L0DeviceInfo

  var props: ze_device_properties_t
  props.stype = ZE_STRUCTURE_TYPE_DEVICE_PROPERTIES
  let res = zeDeviceGetProperties(device, addr props)
  if res != ZE_RESULT_SUCCESS:
    return err[L0DeviceInfo](ekUnknown, "zeDeviceGetProperties failed: " & $res, zeResult = res)

  info.deviceType = props.`type`
  info.vendorId = props.vendorId
  info.deviceId = props.deviceId
  info.name = $cast[cstring](addr props.name[0])
  info.uuid = props.uuid
  info.numSlices = props.numSlices
  info.numSubslicesPerSlice = props.numSubslicesPerSlice
  info.numEUsPerSubslice = props.numEUsPerSubslice
  info.numThreadsPerEU = props.numThreadsPerEU
  info.physicalEUSimdWidth = props.physicalEUSimdWidth
  info.coreClockRate = props.coreClockRate
  info.maxMemAllocSize = props.maxMemAllocSize
  info.maxHardwareContexts = props.maxHardwareContexts
  info.maxCommandQueuePriority = props.maxCommandQueuePriority

  # Get compute properties
  var compProps: ze_device_compute_properties_t
  compProps.stype = ZE_STRUCTURE_TYPE_DEVICE_COMPUTE_PROPERTIES
  let compRes = zeDeviceGetComputeProperties(device, addr compProps)
  if compRes == ZE_RESULT_SUCCESS:
    info.maxTotalGroupSize = compProps.maxTotalGroupSize
    info.maxGroupSizeX = compProps.maxGroupSizeX
    info.maxGroupSizeY = compProps.maxGroupSizeY
    info.maxGroupSizeZ = compProps.maxGroupSizeZ
    info.maxGroupCountX = compProps.maxGroupCountX
    info.maxGroupCountY = compProps.maxGroupCountY
    info.maxGroupCountZ = compProps.maxGroupCountZ
    info.maxSharedLocalMemory = compProps.maxSharedLocalMemory
    info.numSubGroupSizes = compProps.numSubGroupSizes
    for i in 0 ..< int(compProps.numSubGroupSizes):
      info.subGroupSizes.add(compProps.subGroupSizes[i])

  ok(info)

proc l0GetDeviceCount*(driver: L0Driver): NlzResult[int] =
  ## Get number of devices for a driver.
  var count: uint32 = 0
  let res = zeDeviceGet(driver.handle, addr count, nil)
  if res != ZE_RESULT_SUCCESS:
    return err[int](ekUnknown, "zeDeviceGet count failed: " & $res, zeResult = res)
  ok(int(count))

proc l0GetDevices*(driver: L0Driver): NlzResult[seq[L0Device]] =
  ## Get all devices for a driver.
  let countRes = l0GetDeviceCount(driver)
  if countRes.isErr:
    return err[seq[L0Device]](countRes.error)

  let count = uint32(countRes.get)
  if count == 0:
    return ok(newSeq[L0Device]())

  var handles = newSeq[ze_device_handle_t](count)
  var c = count
  let res = zeDeviceGet(driver.handle, addr c, addr handles[0])
  if res != ZE_RESULT_SUCCESS:
    return err[seq[L0Device]](ekUnknown, "zeDeviceGet failed: " & $res, zeResult = res)

  var devices: seq[L0Device] = @[]
  for h in handles:
    let infoRes = getDeviceInfo(h)
    if infoRes.isErr:
      return err[seq[L0Device]](infoRes.error)
    devices.add(L0Device(driver: driver, handle: h, info: infoRes.get))

  ok(devices)

proc l0GetAllDevices*(): NlzResult[seq[L0Device]] =
  ## Get all Level Zero devices across all drivers.
  let driversRes = l0GetDrivers()
  if driversRes.isErr:
    return err[seq[L0Device]](driversRes.error)

  var allDevices: seq[L0Device] = @[]
  for driver in driversRes.get:
    let devsRes = l0GetDevices(driver)
    if devsRes.isErr:
      return err[seq[L0Device]](devsRes.error)
    allDevices.add(devsRes.get)

  ok(allDevices)

proc isGPU*(device: L0Device): bool =
  device.info.deviceType == ZE_DEVICE_TYPE_GPU

proc isCPU*(device: L0Device): bool =
  device.info.deviceType == ZE_DEVICE_TYPE_CPU

proc totalEUs*(device: L0Device): int =
  ## Get total number of Execution Units.
  int(device.info.numSlices) * int(device.info.numSubslicesPerSlice) * int(device.info.numEUsPerSubslice)

proc `$`*(info: L0DeviceInfo): string =
  result = "L0Device: " & info.name & "\n"
  result &= "  Type: " & $info.deviceType & "\n"
  result &= "  Vendor/Device ID: " & $info.vendorId & "/" & $info.deviceId & "\n"
  result &= "  EUs: " & $info.numSlices & " slices x " & $info.numSubslicesPerSlice & " subslices x " & $info.numEUsPerSubslice & " EUs\n"
  result &= "  Max Alloc: " & $(info.maxMemAllocSize div (1024 * 1024)) & " MiB\n"
  result &= "  Max Group Size: " & $info.maxTotalGroupSize

proc `$`*(device: L0Device): string =
  $device.info
