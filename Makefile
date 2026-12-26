SHELL := /bin/bash
PENTEST ?= pentest
OUT := build/phase3
NASM ?= nasm
LLD ?= ld.lld
HOST := lang/memory.pent
KERNEL := kernel/main.pent
TARGET := --target x86_64-none
OVMF_CODE ?= /usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS ?= /usr/share/edk2/x64/OVMF_VARS.4m.fd
export PENTEST_LIMINE_DIR ?= $(HOME)/Projects/Pentest/build/kernel/limine
QEMU_CMD = qemu-system-x86_64 -machine q35 -m 256M -no-reboot -nic none \
	-drive if=pflash,format=raw,readonly=on,file=$(OVMF_CODE) \
	-drive if=pflash,format=raw,snapshot=on,file=$(OVMF_VARS)

.PHONY: all check host kernel emit-c iso run run-uefi clean doctor
all: kernel

$(OUT):
	mkdir -p $@

doctor:
	$(PENTEST) --version
	@for tool in cc clang $(LLD) $(NASM) qemu-system-x86_64 xorriso readelf nm objdump; do command -v $$tool || exit 1; done

check:
	$(PENTEST) check $(HOST)
	$(PENTEST) check $(TARGET) $(KERNEL)
	$(PENTEST) check $(TARGET) kernel/tty.pent

host: | $(OUT)
	PENTEST_EMIT_C=$(abspath $(OUT))/host.c $(PENTEST) build --no-cache $(HOST) -o $(OUT)/damascus

kernel: | $(OUT)
	$(PENTEST) build $(TARGET) --emit elf -o $(OUT)/kernel.elf $(KERNEL)

emit-c: host kernel-c

.PHONY: kernel-c
kernel-c: | $(OUT)
	$(PENTEST) build $(TARGET) --emit c -o $(OUT)/kernel.c $(KERNEL)

run: host
	$(OUT)/damascus

$(OUT)/entry.o: boot/entry.asm | $(OUT)
	$(NASM) -f elf64 -o $@ $<

iso: IMAGE_NAME = damascus
iso: IMAGE_SOURCE = $(KERNEL)
tty-iso: IMAGE_NAME = damascus-tty
# The direct-map fixture requests the Limine boot information adapter.
tty-iso: IMAGE_SOURCE = tests/boot/direct-map.pent
tty-iso: BOOT_KERNEL_OBJECT = $(OUT)/tty.o
tty-iso: BOOT_ELF = $(OUT)/tty-kernel.elf
tty-iso: IMAGE_CONFIG = boot/tty.conf
tty-iso: $(OUT)/tty.o boot/tty.conf

$(OUT)/tty.o: kernel/tty.pent kernel/font.pent kernel/ps2.pent kernel/serial.pent | $(OUT)
	$(PENTEST) build $(TARGET) --emit obj -o $@ $<

BOOT_SEED = $(OUT)/$(IMAGE_NAME)-seed.iso
BOOT_ARTIFACTS = $(BOOT_SEED).artifacts
BOOT_KERNEL_OBJECT = $(BOOT_ARTIFACTS)/kernel.o
BOOT_ELF = $(OUT)/boot-kernel.elf

.PHONY: tty-iso run-tty
iso tty-iso: $(OUT)/entry.o boot/linker.ld tools/kernel/limine.lock
	$(PENTEST) build $(TARGET) --boot limine --emit image -o $(BOOT_SEED) $(IMAGE_SOURCE)
	$(LLD) -m elf_x86_64 -static --gc-sections -T boot/linker.ld \
		-Map=$(BOOT_ELF:.elf=.map) -o $(BOOT_ELF) $(OUT)/entry.o \
		$(BOOT_KERNEL_OBJECT) $(BOOT_ARTIFACTS)/boot.o $(BOOT_ARTIFACTS)/memory.o
	@set -eu; temp=$$(mktemp -d "$(OUT)/iso-build.XXXXXX"); \
	trap 'rm -rf -- "$$temp"' EXIT; \
	config=(); \
	if test -n "$(IMAGE_CONFIG)"; then config=(-map "$(IMAGE_CONFIG)" /limine.conf); fi; \
	xorriso -indev $(BOOT_SEED) -outdev "$$temp/image.iso" \
		-boot_image any replay -map $(BOOT_ELF) /boot/kernel.elf "$${config[@]}"; \
	mv "$$temp/image.iso" $(OUT)/$(IMAGE_NAME).iso

run-tty: tty-iso
	$(QEMU_CMD) -cdrom $(OUT)/damascus-tty.iso -serial file:$(OUT)/tty-console.log

run-uefi: iso
	$(QEMU_CMD) -cdrom $(OUT)/damascus.iso -display none -serial stdio

clean:
	rm -rf $(OUT)

include tests/phase1.mk
include tests/phase2.mk
include tests/phase3.mk

.PHONY: test-tty
test-tty: tty-iso
	python3 tests/tty_qemu.py $(OUT) -- $(QEMU_CMD) -cdrom $(OUT)/damascus-tty.iso

RELEASE_ISO := $(OUT)/release/damascus-v0.1-x86_64.iso
.PHONY: release-iso test-release
release-iso: tty-iso
	bash tools/kernel/package-release.sh $(OUT)/damascus-tty.iso $(RELEASE_ISO)

test-release: release-iso
	mkdir -p $(OUT)/release-test/{uefi-cd,bios-cd,uefi-disk,bios-disk}
	@set -eu; \
	bios=(qemu-system-x86_64 -machine pc -m 256M -no-reboot -nic none); \
	for mode in uefi-cd bios-cd uefi-disk bios-disk; do \
		case "$$mode" in uefi-*) vm=($(QEMU_CMD));; *) vm=("$${bios[@]}");; esac; \
		case "$$mode" in *-cd) media=(-cdrom $(RELEASE_ISO));; \
			*) media=(-drive file=$(RELEASE_ISO),format=raw,snapshot=on);; esac; \
		echo "Testing $$mode"; \
		python3 tests/tty_qemu.py "$(OUT)/release-test/$$mode" -- "$${vm[@]}" "$${media[@]}"; \
	done
