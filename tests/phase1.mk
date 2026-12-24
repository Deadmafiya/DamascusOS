.PHONY: test test-phase1 test-boot
test: test-phase1

test-phase1: check host kernel emit-c
	$(PENTEST) run --no-cache $(HOST) > $(OUT)/run.txt
	diff -u tests/expected.txt $(OUT)/run.txt
	$(OUT)/damascus > $(OUT)/native.txt
	diff -u tests/expected.txt $(OUT)/native.txt
	test -s $(OUT)/host.c && test -s $(OUT)/kernel.c
	readelf -h $(OUT)/kernel.elf | grep -q 'ELF64'
	! $(PENTEST) check tests/reject/token.pent 2> $(OUT)/token.log
	grep -F 'unexpected character' $(OUT)/token.log
	! $(PENTEST) check tests/reject/syntax.pent 2> $(OUT)/syntax.log
	grep -F "expected ':'" $(OUT)/syntax.log
	! $(PENTEST) check $(TARGET) tests/reject/type.pent 2> $(OUT)/type.log
	grep -F 'cannot convert between bool and integer' $(OUT)/type.log
	! $(PENTEST) check $(TARGET) tests/reject/bounds.pent 2> $(OUT)/bounds.log
	grep -F "out of bounds addr" $(OUT)/bounds.log

test-boot: iso
	rm -f $(OUT)/debug.log
	timeout 12s $(QEMU_CMD) -display none -debugcon file:$(OUT)/debug.log || test $$? -eq 124
	printf 'D' | cmp - $(OUT)/debug.log
