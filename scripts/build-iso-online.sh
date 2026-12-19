#!/usr/bin/env bash
# Build the X Linux online installer ISO (Kavrion kernel) with mkxiso.
#
# The ISO embeds the Kavrion kernel (kernel.efi + initramfs.cpio), the
# provisioning/installer scripts and the native xpm/xpkg/xpm-aur binaries as
# direct files. It embeds NO local Kavrion package repository and NO .xp
# packages. The live medium installs Arch packages online from official
# mirrors and AUR packages online via xpm-aur.
#
# Usage: scripts/build-iso-online.sh [OUT_DIR]
#   OUT_DIR default: <workspace>/out/kavrion-online
# Environment:
#   KAVRION_TARGET_DIR  build target dir (default <workspace>/.local/target-iso)
#   KAVRION_WORK_DIR    mkxiso work dir (default <workspace>/.local/tmp/mkxiso-online)
#   KAVRION_XPM_CACHE   shared xpm download cache (default <workspace>/.local/tmp/mkxiso-xpm-cache)
#   SOURCE_DATE_EPOCH   build timestamp (default: current time)
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$root/scripts/env.sh"

out="${1:-$root/out/kavrion-online}"
if [[ "$out" != /* ]]; then out="$(pwd)/$out"; fi
target_dir="${KAVRION_TARGET_DIR:-$root/.local/target-iso}"
work_dir="${KAVRION_WORK_DIR:-$root/.local/tmp/mkxiso-online}"
cache_dir="${KAVRION_XPM_CACHE:-$root/.local/tmp/mkxiso-xpm-cache}"
assets_dir="${KAVRION_ASSETS_DIR:-$root/.local/tmp/iso-online-assets}"
profile="${KAVRION_ISO_PROFILE:-$root/mkxiso/profile}"
mkdir -p "$out" "$target_dir" "$(dirname -- "$work_dir")" "$cache_dir" "$assets_dir"

export CARGO_TARGET_DIR="$target_dir"
export KAVRION_WORKSPACE="$root"

echo "== build native tools (xpm, xpkg, xpm-aur)"
for tool in xpm xpkg xpm-aur; do
    "$root/scripts/repo-cargo.sh" "$tool" build --release --offline
done
xpm_bin="$target_dir/release/xpm"
xpkg_bin="$target_dir/release/xpkg"
xpm_aur_bin="$target_dir/release/xpm-aur"
for bin in "$xpm_bin" "$xpkg_bin" "$xpm_aur_bin"; do
    [[ -x "$bin" ]] || { echo "build-iso-online: missing $bin" >&2; exit 1; }
done

echo "== build Kavrion kernel (UEFI) and official initramfs"
(
    cd "$root"
    cargo xtask uefi --release --offline
)
kernel_efi="$target_dir/x86_64-unknown-uefi/release/kernel-uefi.efi"
[[ -f "$kernel_efi" ]] || { echo "build-iso-online: missing $kernel_efi" >&2; exit 1; }
rm -rf -- "$assets_dir/initramfs"
bash "$root/repos/kernel-packaging/initramfs/build.sh" "$assets_dir/initramfs"
initrd="$assets_dir/initramfs/initramfs.cpio"
[[ -s "$initrd" ]] || { echo "build-iso-online: missing $initrd" >&2; exit 1; }
version="$(sed -n 's/^pkgver=//p' "$root/repos/kernel-packaging/PKGBUILD" | head -1)"
[[ -n "$version" ]] || version="0.1.0"

export KAVRION_KERNEL_EFI="$kernel_efi"
export KAVRION_ONLINE_KERNEL_EFI="$kernel_efi"
export KAVRION_ONLINE_INITRAMFS="$initrd"
export KAVRION_ONLINE_VERSION="$version"
export XPM_BIN="$xpm_bin"
export XPKG_BIN="$xpkg_bin"
export XPM_AUR_BIN="$xpm_aur_bin"

echo "== build X Linux online ISO with mkxiso (Kavrion kernel; no local repo, no .xp packages)"
"$root/mkxiso/mkxiso" \
    --allow-rootless \
    --cache-dir "$cache_dir" \
    -w "$work_dir" \
    -o "$out" \
    "$profile"

iso="$out/kavrion-${SOURCE_DATE_EPOCH:+}*.iso"
find_iso="$(find "$out" -maxdepth 1 -type f -name 'kavrion-*.iso' -printf '%T@ %p\n' | sort -nr | head -1 | cut -d' ' -f2-)"
[[ -n "$find_iso" && -s "$find_iso" ]] || { echo "build-iso-online: no ISO produced under $out" >&2; exit 1; }
printf 'ISO: %s\n' "$find_iso"
printf 'SHA256: %s\n' "$(sha256sum "$find_iso" | cut -d' ' -f1)"
