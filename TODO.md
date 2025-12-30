# TODO - nim-lev0-compute

## Requirements for v0.1.0 (Production Release)

### Hardware Testing Required

- [ ] Test on actual Intel GPU with Level Zero support
- [ ] Verify all FFI bindings work correctly
- [ ] Test driver and device enumeration
- [ ] Test context creation and destruction
- [ ] Test memory allocation (device, host, shared)
- [ ] Test memory copy operations
- [ ] Test module loading (SPIR-V, native)
- [ ] Test kernel launch and execution
- [ ] Test command queue creation and execution
- [ ] Test command list operations (regular and immediate)
- [ ] Test event pool and event operations
- [ ] Test fence synchronization
- [ ] Test timestamp queries
- [ ] Test Unified Shared Memory (USM) operations
- [ ] Verify error handling with real errors

### Integration Testing

- [ ] Test with nim-ml-framework
- [ ] Test with nim-ml-executor
- [ ] Benchmark against raw Level Zero C performance

### Documentation

- [ ] Add API documentation for all public types
- [ ] Add usage examples
- [ ] Add troubleshooting guide

### CI/CD

- [ ] Set up CI with Level Zero runner (if available)
- [ ] Add hardware test workflow

## Current Limitations

1. **No hardware testing** - All current tests run without actual Level Zero hardware
2. **FFI bindings unverified** - Function signatures may have errors
3. **Memory management** - Destructor behavior unverified on real hardware
4. **Error codes** - Some error mappings may be incorrect

## Notes

- Tests can be run with `-d:testWithL0` flag when hardware is available
- Current version: v0.0.10 (development)
- Target production version: v0.1.0
- Package renamed from nim-L0-compute to nim-lev0-compute
