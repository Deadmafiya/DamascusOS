#!/usr/bin/env bash
# Sets up the OSDev + Custom Language toolchain on BlackArch / Arch Linux.
set -euo pipefail

DO_SYNC=0
if [[ "${1:-}" == "--sync" ]]; then
    DO_SYNC=1
fi

PACKAGES=(
    base-devel
    python
    nasm
    clang
    llvm
    lld
    limine
    libisoburn
    mtools
    qemu-desktop
    edk2-ovmf
    gdb
)

echo "==> BlackArch / Arch Linux OSDev + Language Ecosystem Setup"

if ! command -v pacman >/dev/null 2>&1; then
    echo "ERROR: pacman not found. This script is intended for BlackArch / Arch Linux." >&2
    exit 1
fi

if [[ "$DO_SYNC" -eq 1 ]]; then
    echo "==> Full system sync & upgrade (pacman -Syu)..."
    sudo pacman -Syu --needed "${PACKAGES[@]}"
else
    echo "==> Installing required packages (no partial upgrade; pass --sync to run -Syu first)..."
    sudo pacman -S --needed "${PACKAGES[@]}"
fi

# Enable KVM hardware virtualization for current user if Intel VT-x / AMD-V is present
if [[ -e /dev/kvm ]]; then
    if id -nG "$USER" | grep -qw kvm; then
        echo "[OK] User '$USER' is already in the 'kvm' group."
    else
        echo "==> Adding '$USER' to 'kvm' group for fast hardware-accelerated QEMU..."
        sudo usermod -aG kvm "$USER"
        echo "NOTE: Log out and back in (or run 'newgrp kvm') for KVM group membership to take effect."
    fi
else
    echo "[WARN] /dev/kvm not found. Enable Intel VT-x / Virtualization Technology in BIOS for 'make run-kvm'."
    echo "       Regular 'make run' and 'make run-uefi' work via QEMU TCG even without KVM."
fi

echo ""
echo "==> Running environment doctor..."
"$(dirname "$0")/doctor.sh"
