# OS + Custom Language Roadmap

Build the language and kernel together in tight vertical slices—never add a language feature until the kernel actually needs it!

## Phase 1: Foundation (Ready Now)
- [x] Monorepo build system (`Makefile` -> `klangc` -> `nasm` -> `ld.lld` -> `xorriso` + `limine`)
- [x] Higher-half 64-bit boot via Limine (BIOS + UEFI)
- [x] COM1 serial driver (`kernel/drivers/serial.k`) + framebuffer draw test (`kernel/main.k`)
- [x] QEMU + GDB debugging loop (`make debug` / `make gdb`)

## Phase 2: Language Upgrade #1 + CPU Tables
- **Language additions**: `const`, `static` globals, `struct`, typed pointers (`*u8`, `*u64`), `inline asm`
- **Kernel additions**:
  - GDT + TSS (`kernel/arch/x86_64/gdt.k`)
  - IDT + exception handlers (divide-by-zero, page fault `#PF`, double fault `#DF`)
  - PIC / APIC + PIT timer interrupt + PS/2 keyboard driver

## Phase 3: Memory Management + Language Upgrade #2
- **Language additions**: slices/arrays, `enum`, `import` module system (auto-generating headers/symbols)
- **Kernel additions**:
  - Parse Limine Memory Map & HHDM requests in `boot/limine_entry.asm`
  - Physical Frame Allocator (bitmap / buddy)
  - 4-level Paging / Virtual Memory Manager (VMM)
  - Kernel Heap Allocator (`kmalloc` / `kfree`)

## Phase 4: Multitasking, Syscalls & Userland
- **Language additions**: Optional LLVM IR backend (`lang/compiler/codegen_llvm.py`) for `-O2` optimization, or SSA IR + linear-scan register allocator
- **Kernel additions**:
  - Preemptive round-robin scheduler (context switch)
  - Ring-3 user mode + `syscall` / `sysret` ABI
  - VFS + Initramfs (`tar` or `ext2` loaded via Limine module request)
  - ELF64 userland loader -> run your first shell from `userland/`!

## Phase 5: Self-Hosting Milestone
- Rewrite `klangc` in your own language inside `lang/selfhost/`
- Compile it with Stage-0 -> run it on Linux -> port it to MyOS userland -> compile MyOS inside MyOS!
