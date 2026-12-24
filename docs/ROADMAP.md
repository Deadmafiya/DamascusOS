# Damascus roadmap

## Phase 1 · Pentest on Linux

- [x] Specify the [language subset](../lang/SPEC.md) and target boundaries.
- [x] Reuse Pentest 1.1.0's C++ frontend, semantic checks and C generators.
- [x] Exercise integers, variables, functions, branches, loops, strings
      and lists in the Linux memory-map model.
- [x] Exercise static types, fixed arrays and struct layout in a kernel.
- [x] Boot the marker under QEMU with UEFI.

## Next · Kernel language support

Extend the official freestanding backend with general control flow and
mutable loop state. Add compiler regressions before porting the serial
driver and framebuffer drawing from the archived prototype. Verify memory
map handling on real boot data. Keep all Damascus code in Pentest.

## Later

Develop memory management, interrupts, scheduling and a syscall ABI.
Build Pentest user programs and work toward a self-hosting compiler.
