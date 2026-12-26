# Damascus roadmap

## Phase 1 · Pentest on Linux

- [x] Specify the [language subset](../lang/SPEC.md) and target boundaries.
- [x] Reuse Pentest 1.1.0's C++ frontend, semantic checks and C generators.
- [x] Exercise integers, variables, functions, branches, loops, strings
      and lists in the Linux memory-map model.
- [x] Exercise static types, fixed arrays and struct layout in a kernel.
- [x] Boot the marker under QEMU with UEFI.

## Phase 2 · Pentest 1.2.0 on x86_64-none

| Requirement | Evidence and limits |
|---|---|
| Fixed widths | The serial path uses u8 data, u16 ports, u32 retries and a u64 sent count. |
| Direct memory | Bounded pointers support runtime indexing, load and store. Raw integer addresses and arbitrary MMIO remain unavailable. |
| Assembly | CPU intrinsics emit in, out, cli, pause, mfence and hlt. General inline assembly and external assembly linkage remain open. |
| Layout | Compile-time assertions check a five-byte packed header, unaligned u32 field, nested array and 16-byte packet alignment. |
| Volatile access | The emitter declares packet storage volatile. UART I/O uses volatile instructions with memory clobbers. |
| Freestanding | The ELF check rejects unresolved references, dynamic segments and an interpreter. The kernel uses no hosted runtime, libc or GC. |

The serial driver uses mutable locals, runtime arithmetic, branching and
bounded polling. A successful transmission writes D to QEMU port 0xe9.
A missing UART or exhausted retry budget writes E. Both paths halt with
interrupts disabled. The boot test checks the banner and both markers.

The updated compiler also supports 16/32-bit port I/O, interrupt masking,
load/store fences, conditional expressions and loop control. Its kernel
functions still use scalar parameters and internal linkage. Pointer and
aggregate arguments, recursion and forward calls remain outside the
documented subset. The kernel checker rejects u128. Hosted text, dynamic
collections and heap allocation are unavailable in this target.

### Pentest 1.3.0 integration

The kernel verifies mapped storage, volatile MMIO access through a
RAM stand-in, and an inline assembly read of CR0. A separate QEMU
fixture tests a u64 round-trip through Limine's direct map.

## Phase 3 · Booting

- [x] Verify QEMU, NASM and LLD on the development machine.
- [x] Boot using pinned Limine under OVMF UEFI.
- [x] Link with the Damascus linker script and NASM entry.
- [x] Set a 64 KiB stack and hand off through the Limine wrapper to Pentest.
- [x] Capture the initial COM1 character and full banner in QEMU.

## Phase 4 · TTY

- [x] Draw an original 5×7 font on the Limine framebuffer.
- [x] Support the cursor, line breaks, backspace, wrapping and scrolling.
- [x] Initialize the GDT, TSS, IDT and 8259 PIC in the TTY image.
- [x] Read a QEMU PS/2 keyboard through IRQ1.
- [x] Read a bounded line and run help, clear and echo.
- [x] Render a panic message to the framebuffer and COM1 on CPU exceptions.

## Next

Build memory management and scheduling in Pentest. See the
[Pentest feature checklist](PENTEST-CHECKLIST.md) for compiler coverage
and Damascus acceptance tests.
