# Damascus

Damascus is an x86-64 OS project written in Pentest. Phase 1 builds a
Linux memory-map example and a freestanding UEFI boot marker. Both use the
official Pentest 1.1.0 compiler. See the [one-page spec](lang/SPEC.md)
and [roadmap](docs/ROADMAP.md).

## Build on Linux x86-64

Install Pentest with its runtime, GNU Make, a host C compiler, Clang,
LLD and binutils. Select a different compiler with
`make PENTEST=/path/to/build/pentest test`.

```sh
make doctor       # inspect compiler and tool paths
make check        # validate both Pentest programs
make run          # count pages in a synthetic memory map
make emit-c       # inspect build/phase1/host.c and kernel.c
make test         # compare uncached and native output and test diagnostics
make kernel       # build/phase1/kernel.elf
```

[The host program](lang/memory.pent) prints the following report.

```text
Damascus
usable pages 5
reserved pages 2
```

## Boot the kernel marker

Install xorriso, QEMU x86-64 and OVMF. Use the Pentest checkout's
provisioned Limine v8.7.0 files. The compiler verifies them against
[the lockfile](tools/kernel/limine.lock) copied from Pentest 1.1.0.
If missing, run the upstream provisioning command once.

```sh
(cd ~/Projects/Pentest && python3 tools/kernel/provision.py)
make iso          # build/phase1/damascus.iso
make test-boot    # check the exact debug byte after 12 seconds
make run-uefi     # watch for D in the terminal, then press Ctrl-C
```

Override PENTEST_LIMINE_DIR for another asset directory and OVMF_CODE
and OVMF_VARS for other firmware paths. Defaults match the local Arch
setup. [The kernel](kernel/main.pent) transfers byte 68 through a struct,
typed function and array, writes it to QEMU debug port 0xe9 and halts.
The display stays blank.

Only .pent files supply Damascus program code. The compiler, C toolchain,
Limine and build tools are external dependencies. The previous KLang
starter is archived under legacy/ and excluded from this build. Older
artifacts outside build/phase1/ belong to that starter. Running
`make clean` removes only build/phase1/.
