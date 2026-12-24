# Userland

Once the kernel has virtual memory, Ring-3 transitions, and a `syscall` ABI (Phase 4 in `docs/ROADMAP.md`), place:
- `userland/lib/` — Your language's standard library (syscall wrappers, allocator, formatting)
- `userland/init/` — First PID-1 userland process
- `userland/shell/` — Interactive shell written in your language

Because `lang/` and `kernel/` live in this same repository, `userland/` shares the exact same compiler (`klangc`) and can be bundled into an initramfs module loaded by Limine (`module_path: boot():/boot/initrd.tar`).
