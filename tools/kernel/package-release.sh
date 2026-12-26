#!/usr/bin/env bash
set -euo pipefail

tty_image=$1
release_image=$2
tool_dir=$(cd "$(dirname "$0")" && pwd)
limine_rev=aad3edd370955449717a334f0289dee10e2c5f01
cache=$(dirname "$tty_image")/limine-v8
mkdir -p "$cache" "$(dirname "$release_image")"
stage=$(mktemp -d "$(dirname "$release_image")/.package.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

# Match the BIOS installer and stages to Pentest's pinned UEFI assets.
while read -r digest file; do
    [[ "$digest" != \#* ]] || continue
    if ! printf '%s  %s\n' "$digest" "$cache/$file" | sha256sum --check --status; then
        curl --fail --silent --show-error --location --retry 2 \
            "https://raw.githubusercontent.com/limine-bootloader/limine/$limine_rev/$file" \
            -o "$stage/$file"
        printf '%s  %s\n' "$digest" "$stage/$file" | sha256sum --check
        mv "$stage/$file" "$cache/$file"
    fi
done < "$tool_dir/limine-bios.lock"
cc -O2 -std=c99 "$cache/limine.c" -o "$stage/limine"

# Preserve the verified UEFI files, license, config and tested TTY ELF.
xorriso -osirrox on -indev "$tty_image" -extract / "$stage/tree"
cp "$cache/limine-bios-cd.bin" "$cache/limine-bios.sys" "$stage/tree/boot/"
xorriso -as mkisofs -uid 0 -gid 0 -V DAMASCUS \
    -b boot/limine-bios-cd.bin -no-emul-boot -boot-load-size 4 -boot-info-table \
    --efi-boot boot/limine-uefi-cd.bin -no-emul-boot \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    -o "$stage/damascus.iso" "$stage/tree"
"$stage/limine" bios-install "$stage/damascus.iso"
mv "$stage/damascus.iso" "$release_image"
(
    cd "$(dirname "$release_image")"
    sha256sum "$(basename "$release_image")" > SHA256SUMS
)
