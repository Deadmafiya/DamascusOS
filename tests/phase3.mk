.PHONY: test-phase3
test-phase3: iso
	@set -euo pipefail; elf=$(OUT)/boot-kernel.elf; \
	entry=$$(readelf -hW "$$elf" | awk '/Entry point address:/ {print $$NF}'); \
	label=$$(nm -n "$$elf" | awk '$$3 == "damascus_start" {print "0x" $$1}'); \
	test "$$entry" = "$$label"; \
	top=$$(nm -n "$$elf" | awk '$$3 == "damascus_stack_top" {print "0x" $$1}'); \
	bottom=$$(nm -n "$$elf" | awk '$$3 == "damascus_stack_bottom" {print "0x" $$1}'); \
	test -n "$$top"; test -n "$$bottom"; \
	test "$$((top - bottom))" -eq 65536; \
	test "$$((top & 15))" -eq 0; \
	readelf -SW "$$elf" | grep -E '\.boot_stack[[:space:]]+NOBITS'; \
	nm -u "$$elf" > $(OUT)/boot-undefined.txt; \
	test ! -s $(OUT)/boot-undefined.txt; \
	readelf -lW "$$elf" > $(OUT)/boot-segments.txt; \
	if grep -E 'INTERP|DYNAMIC' $(OUT)/boot-segments.txt; then exit 1; else test "$$?" -eq 1; fi; \
	objdump -d --disassemble=damascus_start "$$elf" > $(OUT)/entry.txt; \
	grep -E 'lea.*%rsp.*damascus_stack_top' $(OUT)/entry.txt; \
	grep -E 'call.*<limine_start>' $(OUT)/entry.txt; \
	objdump -d --disassemble=limine_start "$$elf" | grep -E 'call.*<kstart>'
	@set -euo pipefail; temp=$$(mktemp -d "$(OUT)/iso-check.XXXXXX"); \
	trap 'rm -rf -- "$$temp"' EXIT; \
	xorriso -osirrox on -indev $(OUT)/damascus.iso -extract /boot/kernel.elf "$$temp/kernel.elf"; \
	cmp $(OUT)/boot-kernel.elf "$$temp/kernel.elf"

test: test-phase3

test-boot: test-phase3
