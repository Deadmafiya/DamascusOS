.PHONY: test-phase2 test-boot
test: test-phase2

test-phase2: kernel kernel-c
	grep -F "_Alignas(16) volatile struct rec_Packet" $(OUT)/kernel.c
	! $(PENTEST) check $(TARGET) tests/reject/alignment.pent 2> $(OUT)/alignment.log
	grep -F 'record alignment must be a power of two' $(OUT)/alignment.log
	nm -u $(OUT)/kernel.elf > $(OUT)/undefined.txt
	test ! -s $(OUT)/undefined.txt
	readelf -lW $(OUT)/kernel.elf > $(OUT)/segments.txt
	! grep -E 'INTERP|DYNAMIC' $(OUT)/segments.txt
	objdump -d $(OUT)/kernel.elf > $(OUT)/instructions.txt
	@for op in cli in out pause mfence hlt; do grep -qw "$$op" $(OUT)/instructions.txt || exit 1; done
	grep -F "%cr0" $(OUT)/instructions.txt

# Stop only our QEMU process, including on a failed check or interrupted run.
define boot_probe
	@set -eu; log=$(OUT)/$(1).log; rm -f "$$log"; \
	$(QEMU_CMD) -cdrom $(OUT)/$(4).iso -display none -debugcon file:$$log -serial $(2) & pid=$$!; \
	trap 'kill "$$pid" 2>/dev/null || true; wait "$$pid" || true' EXIT; \
	for n in {1..45}; do \
		kill -0 "$$pid" || exit 1; \
		if test -s "$$log"; then break; fi; sleep 1; \
	done; \
	printf '%s' '$(3)' | cmp - "$$log"
endef

$(OUT)/direct-map.iso: tests/boot/direct-map.pent tools/kernel/limine.lock | $(OUT)
	$(PENTEST) build $(TARGET) --boot limine --emit image -o $@ $<

test-boot: iso $(OUT)/direct-map.iso
	rm -f $(OUT)/serial.log
	$(call boot_probe,debug,file:$(OUT)/serial.log,D,damascus)
	printf 'Damascus ready\r\n' > $(OUT)/banner.txt
	tail -c 16 $(OUT)/serial.log | cmp - $(OUT)/banner.txt
	$(call boot_probe,no-uart,none,E,damascus)
	$(call boot_probe,direct-map,none,M,direct-map)
