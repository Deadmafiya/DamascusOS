#!/usr/bin/env bash
# Verifies that all required tools and firmware files are installed on BlackArch.
set -euo pipefail

FAIL=0

check_cmd() {
    local cmd="$1"
    local pkg="$2"
    if command -v "$cmd" >/dev/null 2>&1; then
        printf "[OK]   %-20s (%s)\n" "$cmd" "$(command -v "$cmd")"
    else
        printf "[MISS] %-20s -> install Arch package: %s\n" "$cmd" "$pkg"
        FAIL=1
    fi
}

check_file() {
    local path="$1"
    local pkg="$2"
    if [[ -f "$path" ]]; then
        printf "[OK]   %s\n" "$path"
    else
        printf "[MISS] %s -> install Arch package: %s\n" "$path" "$pkg"
        FAIL=1
    fi
}

echo "==> Checking toolchain binaries"
check_cmd python3            python
check_cmd make               base-devel
check_cmd nasm               nasm
check_cmd ld.lld             lld
check_cmd clang              clang
check_cmd llvm-objdump       llvm
check_cmd xorriso            libisoburn
check_cmd limine             limine
check_cmd qemu-system-x86_64 qemu-desktop
check_cmd gdb                gdb

echo ""
echo "==> Checking Limine & UEFI OVMF assets"
check_file /usr/share/limine/BOOTX64.EFI          limine
check_file /usr/share/limine/limine-bios.sys      limine
check_file /usr/share/limine/limine-bios-cd.bin   limine
check_file /usr/share/limine/limine-uefi-cd.bin   limine
check_file /usr/share/edk2/x64/OVMF_CODE.4m.fd    edk2-ovmf
check_file /usr/share/edk2/x64/OVMF_VARS.4m.fd    edk2-ovmf

echo ""
echo "==> Checking KVM acceleration"
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    echo "[OK]   /dev/kvm is accessible (use 'make run-kvm')"
elif [[ -e /dev/kvm ]]; then
    echo "[INFO] /dev/kvm exists, but user '$USER' lacks rw permission (add to 'kvm' group)"
else
    echo "[INFO] /dev/kvm not present (QEMU TCG software emulation still works via 'make run')"
fi

echo ""
echo "==> Running KLang Stage-0 compiler unit tests"
python3 -m unittest discover -s lang/tests -v

if [[ "$FAIL" -ne 0 ]]; then
    echo ""
    echo "Some dependencies are missing. Run: ./scripts/setup-blackarch.sh"
    exit 1
fi

echo ""
echo "All checks passed! Run 'make run' or 'make run-uefi' to boot your OS."
