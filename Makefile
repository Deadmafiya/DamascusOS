PENTEST ?= pentest
OUT := build/phase1
HOST := lang/memory.pent
KERNEL := kernel/main.pent
TARGET := --target x86_64-none
OVMF_CODE ?= /usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS ?= /usr/share/edk2/x64/OVMF_VARS.4m.fd
export PENTEST_LIMINE_DIR ?= $(HOME)/Projects/Pentest/build/kernel/limine
QEMU_CMD = qemu-system-x86_64 -machine q35 -m 256M -no-reboot -nic none \
	-drive if=pflash,format=raw,readonly=on,file=$(OVMF_CODE) \
	-drive if=pflash,format=raw,snapshot=on,file=$(OVMF_VARS) \
	-cdrom $(OUT)/damascus.iso

.PHONY: all check host kernel emit-c iso run run-uefi clean doctor
all: host kernel

$(OUT):
	mkdir -p $@

doctor:
	$(PENTEST) --version
	@for tool in cc clang ld.lld readelf; do command -v $$tool || exit 1; done

check:
	$(PENTEST) check $(HOST)
	$(PENTEST) check $(TARGET) $(KERNEL)

host: | $(OUT)
	PENTEST_EMIT_C=$(abspath $(OUT))/host.c $(PENTEST) build --no-cache $(HOST) -o $(OUT)/damascus

kernel: | $(OUT)
	$(PENTEST) build $(TARGET) --emit elf -o $(OUT)/kernel.elf $(KERNEL)

emit-c: host
	$(PENTEST) build $(TARGET) --emit c -o $(OUT)/kernel.c $(KERNEL)

run: host
	$(OUT)/damascus

iso: | $(OUT)
	$(PENTEST) build $(TARGET) --boot limine --emit image -o $(OUT)/damascus.iso $(KERNEL)

run-uefi: iso
	$(QEMU_CMD) -display none -debugcon stdio

clean:
	rm -rf $(OUT)

include tests/phase1.mk
