# Damascus

Damascus is a freestanding x86-64 kernel written in Pentest. The v0.1
release boots a framebuffer terminal with a PS/2 keyboard and a small shell.

## Boot the v0.1 release

Download `damascus-v0.1-x86_64.iso` and `SHA256SUMS` from the
[v0.1 release](https://github.com/Deadmafiya/DamascusOS/releases/tag/v0.1).
Run `sha256sum -c SHA256SUMS` in the download directory. Attach the ISO as
a virtual CD/DVD in an x86-64 VM and boot with BIOS or UEFI. For QEMU,
a quick BIOS test is:

```sh
qemu-system-x86_64 -m 256 -cdrom damascus-v0.1-x86_64.iso
```

The hybrid image has BIOS and UEFI boot entries and can boot as raw
disk media. Use a 64-bit x86 CPU, a supported firmware framebuffer,
and a PS/2 keyboard or virtual PS/2 controller. Disable Secure Boot for
this unsigned image. USB-only keyboards and physical hardware remain
untested. QEMU is the reference VM.

Build the release image with `make release-iso`. Run `make test-release`
to exercise the hybrid image as a CD and a raw disk under both QEMU
firmware modes. The release target downloads and verifies the BIOS
files from the same Limine revision as the UEFI files.

## Use the TTY

Run `make run-tty` and focus the QEMU window. Damascus draws an 80×25
text grid with a block cursor on Limine's framebuffer and accepts a
US-layout PS/2 keyboard. Type commands at the `damascus:~#` prompt in
the QEMU window. COM1 output goes to `build/phase3/tty-console.log`.
Type `help`, `clear` or `echo hello`. Enter submits a line and Backspace
edits it. Lines are capped at 80 bytes. The diagnostic command `panic`
deliberately triggers an invalid opcode. The exception handler shows
`PANIC: CPU FAULT` on the framebuffer and COM1, then halts.

```sh
make tty-iso      # build/phase3/damascus-tty.iso
make test-tty     # QEMU input, serial output and framebuffer regression
```

The TTY image uses the same NASM entry and linker as the serial boot image.
Its Pentest object links to the pinned Limine wrapper's pixel and display
services. Python 3 is used only by the QEMU regression harness.

## Build and boot

Use Pentest 1.3.0, GNU Make, Bash, Clang, NASM, LLD and GNU binutils.
The ISO and boot tests also use xorriso, QEMU x86-64, OVMF and the
official compiler's pinned Limine v8.7.0 assets. If the assets are
missing, run the upstream provisioning command once.

```sh
(cd ~/Projects/Pentest && python3 tools/kernel/provision.py)
make              # build/phase3/kernel.elf
make test-phase2  # check generated storage, machine code and ELF linkage
make test-phase3  # verify the stack, entry point and packaged ELF
make iso          # build/phase3/damascus.iso
make test-boot    # test COM1, missing UART and a Limine direct-map round-trip
make run-uefi     # serial console on stdout, Ctrl-C to exit
```

Override PENTEST for a local compiler binary, PENTEST_LIMINE_DIR for
another asset directory, and OVMF_CODE and OVMF_VARS for other firmware
paths. Defaults match the local Arch setup. Pentest verifies the pinned
[Limine assets](tools/kernel/limine.lock) and supplies the protocol wrapper.

Limine enters `damascus_start`. The assembly stub clears the direction
flag, masks interrupts, and sets RSP to a dedicated 64 KiB stack.
It calls Pentest's Limine wrapper, which checks the boot protocol and
transfers control to the compiled Pentest entry `kstart`. The first
character Damascus sends to COM1 is `D`, from `Damascus ready`.

[Assembly entry](boot/entry.asm) · [Linker script](boot/linker.ld)
Use `make clean` to remove build/phase3/ only.

[Kernel entry](kernel/main.pent) · [Serial driver](kernel/serial.pent) ·
[Language spec](lang/SPEC.md) · [Roadmap](docs/ROADMAP.md)

## Development checks

The optional [Phase 1 example](lang/memory.pent) counts synthetic memory
pages on the development machine. It requires a host C compiler and the
Pentest runtime. It is never linked into the kernel. Use `make run` for
that example, `make test` for the non-boot checks and
`make kernel-c` to inspect the generated freestanding translation unit.
The old KLang prototype is archived in legacy/ and excluded from the build.
