# MyOS — Single-Project OS + Custom Programming Language Ecosystem (BlackArch)

Everything lives in **one unified monorepo**:
- `lang/` — Your own programming language compiler (**Stage-0 KLang**, targeting freestanding x86_64 NASM assembly)
- `boot/` — Limine higher-half x86_64 boot trampoline, config, and linker script (boots both BIOS & UEFI)
- `kernel/` — Your 64-bit OS kernel written in your custom language (`.k`) + minimal x86_64 hardware primitives
- `userland/` — Future Ring-3 programs & standard library
- `scripts/` — BlackArch (`pacman`) setup and environment doctor

## 1. BlackArch Setup (One Command)

BlackArch is Arch-based, so every dependency comes straight from official Arch repositories (no 45-minute GCC cross-compiler build needed—we use `clang`/`lld`/`nasm` + `limine`):

```bash
chmod +x scripts/setup-blackarch.sh scripts/doctor.sh
./scripts/setup-blackarch.sh
# Tip: pass --sync if you want a full `pacman -Syu` first. Never run partial `pacman -Sy <pkg>` upgrades!
```

Verify your setup at any time:
```bash
make doctor
```

## 2. Build & Boot Your OS

```bash
make run           # Compile .k -> .asm -> kernel.elf -> hybrid ISO -> boot in QEMU (BIOS)
make run-uefi      # Boot the same ISO under UEFI (edk2-ovmf)
make run-kvm       # Boot with hardware KVM acceleration (requires /dev/kvm + kvm group)
make run-headless  # Serial-only terminal boot (no QEMU GUI window)
```

You will see COM1 serial logs right in your terminal **and** a framebuffer test card drawn by `kernel/main.k` in the QEMU window.

## 3. Debugging & Inspection (BlackArch Friendly)

```bash
# Terminal 1: start QEMU paused with GDB stub on :1234
make debug

# Terminal 2: attach GDB with kernel DWARF symbols and break at kmain
make gdb

# Inspect generated assembly for any .k file
cat build/kernel/main.asm

# Disassemble or inspect final higher-half ELF64 kernel
make disasm
make inspect

# Run compiler unit tests
make test
```

## 4. Making the Language Truly Yours

1. Rename the extension (`.k`), CLI (`klangc`), and keywords in `lang/compiler/lexer.py` & `parser.py`.
2. Read `lang/SPEC.md` for the grammar and ABI rules.
3. Follow `docs/ROADMAP.md` to grow the language and kernel together (GDT/IDT -> PMM/VMM -> Scheduler -> Self-hosting).
