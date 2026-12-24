# MyOS Single-Project Monorepo Makefile (BlackArch / Arch Linux)
SHELL := /bin/bash

BUILD_DIR    := build
ISO_ROOT     := $(BUILD_DIR)/iso_root
KERNEL_ELF   := $(BUILD_DIR)/kernel.elf
ISO_IMAGE    := $(BUILD_DIR)/myos.iso

PYTHON       := python3
KLANGC       := $(PYTHON) -m lang.compiler.cli
NASM         := nasm
LD           := ld.lld
OBJDUMP      := llvm-objdump
XORRISO      := xorriso
LIMINE_BIN   := limine
LIMINE_DIR   := /usr/share/limine
QEMU         := qemu-system-x86_64
GDB          := gdb

OVMF_CODE    := /usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS    := /usr/share/edk2/x64/OVMF_VARS.4m.fd
OVMF_VARS_RW := $(BUILD_DIR)/OVMF_VARS.4m.fd

NASMFLAGS    := -f elf64 -g -F dwarf
LDFLAGS      := -T boot/linker.ld -nostdlib -static -z max-page-size=0x1000

# Sources (auto-discovered inside the single monorepo)
KLANG_SRCS   := $(shell find kernel -name '*.k' | sort)
ASM_SRCS     := boot/limine_entry.asm $(shell find kernel -name '*.asm' | sort)

KLANG_ASMS   := $(patsubst %.k,$(BUILD_DIR)/%.asm,$(KLANG_SRCS))
KLANG_OBJS   := $(patsubst %.k,$(BUILD_DIR)/%.k.o,$(KLANG_SRCS))
ASM_OBJS     := $(patsubst %.asm,$(BUILD_DIR)/%.asm.o,$(ASM_SRCS))
ALL_OBJS     := $(ASM_OBJS) $(KLANG_OBJS)

QEMU_COMMON  := -M q35 -m 256M -cdrom $(ISO_IMAGE) -serial stdio -no-reboot -no-shutdown

.PHONY: all kernel iso run run-uefi run-kvm run-headless debug gdb disasm inspect test doctor clean
.PRECIOUS: $(KLANG_ASMS)

all: iso

kernel: $(KERNEL_ELF)

iso: $(ISO_IMAGE)

# 1. Compile custom language (.k) -> freestanding x86_64 NASM (.asm)
$(BUILD_DIR)/%.asm: %.k $(wildcard lang/compiler/*.py)
	@mkdir -p $(dir $@)
	$(KLANGC) $< -o $@

# 2. Assemble generated .asm -> ELF64 object
$(BUILD_DIR)/%.k.o: $(BUILD_DIR)/%.asm
	@mkdir -p $(dir $@)
	$(NASM) $(NASMFLAGS) $< -o $@

# 3. Assemble hand-written boot/arch .asm -> ELF64 object
$(BUILD_DIR)/%.asm.o: %.asm
	@mkdir -p $(dir $@)
	$(NASM) $(NASMFLAGS) $< -o $@

# 4. Link higher-half ELF64 kernel
$(KERNEL_ELF): $(ALL_OBJS) boot/linker.ld
	@mkdir -p $(dir $@)
	$(LD) $(LDFLAGS) $(ALL_OBJS) -o $@
	@echo "[OK] Linked $(KERNEL_ELF)"

# 5. Build BIOS + UEFI hybrid bootable ISO using Arch's Limine package
$(ISO_IMAGE): $(KERNEL_ELF) boot/limine.conf
	@rm -rf $(ISO_ROOT)
	@mkdir -p $(ISO_ROOT)/boot/limine $(ISO_ROOT)/EFI/BOOT
	cp $(KERNEL_ELF) $(ISO_ROOT)/boot/kernel.elf
	cp boot/limine.conf $(ISO_ROOT)/boot/limine/limine.conf
	cp $(LIMINE_DIR)/limine-bios.sys \
	   $(LIMINE_DIR)/limine-bios-cd.bin \
	   $(LIMINE_DIR)/limine-uefi-cd.bin \
	   $(ISO_ROOT)/boot/limine/
	cp $(LIMINE_DIR)/BOOTX64.EFI $(ISO_ROOT)/EFI/BOOT/
	$(XORRISO) -as mkisofs -R -r -J \
		-b boot/limine/limine-bios-cd.bin \
		-no-emul-boot -boot-load-size 4 -boot-info-table -hfsplus \
		-apm-block-size 2048 \
		--efi-boot boot/limine/limine-uefi-cd.bin \
		-efi-boot-part --efi-boot-image --protective-msdos-label \
		$(ISO_ROOT) -o $(ISO_IMAGE)
	$(LIMINE_BIN) bios-install $(ISO_IMAGE)
	@echo "[OK] Built hybrid BIOS+UEFI image: $(ISO_IMAGE)"

# ---------------------------------------------------------------------------
# Run & Debug Targets
# ---------------------------------------------------------------------------
run: $(ISO_IMAGE)
	$(QEMU) $(QEMU_COMMON)

run-uefi: $(ISO_IMAGE)
	@cp -n $(OVMF_VARS) $(OVMF_VARS_RW) 2>/dev/null || cp $(OVMF_VARS) $(OVMF_VARS_RW)
	$(QEMU) $(QEMU_COMMON) \
		-drive if=pflash,unit=0,format=raw,readonly=on,file=$(OVMF_CODE) \
		-drive if=pflash,unit=1,format=raw,file=$(OVMF_VARS_RW)

run-kvm: $(ISO_IMAGE)
	$(QEMU) $(QEMU_COMMON) -enable-kvm -cpu host

run-headless: $(ISO_IMAGE)
	$(QEMU) $(QEMU_COMMON) -display none

# Launch QEMU paused with GDB stub on tcp::1234
debug: $(ISO_IMAGE)
	$(QEMU) $(QEMU_COMMON) -s -S -d int,cpu_reset -D $(BUILD_DIR)/qemu.log

# Attach GDB in a second terminal while `make debug` is running
gdb: $(KERNEL_ELF)
	$(GDB) $(KERNEL_ELF) \
		-ex "target remote localhost:1234" \
		-ex "break kmain" \
		-ex "continue"

# Inspect generated assembly & final ELF sections/disassembly
disasm: $(KERNEL_ELF)
	$(OBJDUMP) -d -M intel $(KERNEL_ELF) | less

inspect: $(KERNEL_ELF)
	readelf -lhS $(KERNEL_ELF)

# Run Stage-0 compiler unit tests (no QEMU required)
test:
	$(PYTHON) -m unittest discover -s lang/tests -v

doctor:
	./scripts/doctor.sh

clean:
	rm -rf $(BUILD_DIR)
