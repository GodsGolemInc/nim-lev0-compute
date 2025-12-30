# nim-lev0-compute

Intel Level Zero compute backend for Nim ML framework.

## Status

**Development Version (v0.0.x)** - Not production ready.

### Warning

This library has NOT been tested on actual Level Zero hardware. Current tests only verify:
- FFI type definitions and enum values
- Error handling logic
- Data structure creation
- String representations

**The following are NOT tested:**
- Actual Level Zero hardware interaction
- Real FFI function calls to Level Zero libraries
- GPU memory allocation
- Kernel execution
- Synchronization primitives (Events, Fences)
- Timestamp queries
- Unified Shared Memory

Use at your own risk until hardware testing is complete.

## Requirements

- Nim >= 2.0.0
- Intel oneAPI Level Zero (for runtime)
- Intel GPU with Level Zero support

## Installation

```bash
nimble install nim_lev0_compute
```

## Usage

```nim
import nim_lev0_compute

# Initialize Level Zero
let initRes = l0Init()
if initRes.isOk:
  # Get driver count
  let countRes = l0GetDriverCount()
  if countRes.isOk:
    echo "Found ", countRes.get, " Level Zero drivers"
```

## Running Tests

```bash
# Without Level Zero hardware (type/error tests only)
nimble test

# With Level Zero hardware
nim c -d:testWithL0 -r tests/test_all.nim
```

## License

Apache-2.0
