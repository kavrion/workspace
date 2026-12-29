#!/usr/bin/env bash
# Build the X online installer ISO (Kavrion kernel) with mkxiso.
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
#   SOURCE_DATE_EPOCH   build timestamp (default: profile/source-date-epoch)
set -euo pipefail
umask 0022
export LC_ALL=C.UTF-8
export TZ=UTC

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

if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
    if [[ -s "$profile/source-date-epoch" ]]; then
        SOURCE_DATE_EPOCH="$(tr -d '[:space:]' <"$profile/source-date-epoch")"
    else
        echo "build-iso-online: SOURCE_DATE_EPOCH is not set and $profile/source-date-epoch is missing" >&2
        exit 1
    fi
fi
[[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]+$ ]] || { echo "build-iso-online: invalid SOURCE_DATE_EPOCH='$SOURCE_DATE_EPOCH'" >&2; exit 1; }
export SOURCE_DATE_EPOCH

export CARGO_TARGET_DIR="$target_dir"
export KAVRION_WORKSPACE="$root"
if [[ -z "${RUSTUP_TOOLCHAIN:-}" && -f "$root/rust-toolchain.toml" ]]; then
    RUSTUP_TOOLCHAIN="$(sed -n 's/^[[:space:]]*channel[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$root/rust-toolchain.toml" | head -1)"
    [[ -n "$RUSTUP_TOOLCHAIN" ]] && export RUSTUP_TOOLCHAIN
fi
rustflags="${RUSTFLAGS:-}"
for prefix in "$root=/src/kavrion" "$target_dir=/build/target" "${HOME:-/root}/.cargo=/cargo" "${HOME:-/root}/.rustup=/rust"; do
    case " $rustflags " in
        *" --remap-path-prefix=$prefix "*) ;;
        *) rustflags="${rustflags:+$rustflags }--remap-path-prefix=$prefix" ;;
    esac
done
if [[ -n "${CARGO_HOME:-}" ]]; then
    case " $rustflags " in
        *" --remap-path-prefix=$CARGO_HOME=/cargo "*) ;;
        *) rustflags="${rustflags:+$rustflags }--remap-path-prefix=$CARGO_HOME=/cargo" ;;
    esac
fi
export RUSTFLAGS="$rustflags"

echo "== build native tools (xpm, xpkg, xpm-aur)"
for tool in xpm xpkg xpm-aur; do
    "$root/scripts/repo-cargo.sh" "$tool" build --release --locked --offline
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
normalize_pe() {
    local file="$1" pe_off magic checksum_off
    pe_off="$(od -An -t u4 -j 60 -N4 "$file" 2>/dev/null | tr -d '[:space:]')"
    [[ "$pe_off" =~ ^[0-9]+$ ]] || return 1
    magic="$(od -An -t u2 -j $((pe_off + 24)) -N2 "$file" 2>/dev/null | tr -d '[:space:]')"
    case "$magic" in
        523) checksum_off=$((pe_off + 24 + 64)) ;;
        267) checksum_off=$((pe_off + 24 + 68)) ;;
        *) return 1 ;;
    esac
    printf '\0\0\0\0' | dd of="$file" bs=1 seek=$((pe_off + 8)) conv=notrunc status=none || return 1
    printf '\0\0\0\0' | dd of="$file" bs=1 seek="$checksum_off" conv=notrunc status=none || return 1
}
normalize_pe "$kernel_efi" || { echo "build-iso-online: could not normalize PE timestamp of $kernel_efi" >&2; exit 1; }
rm -rf -- "$assets_dir/initramfs"
bash "$root/repos/packaging/initramfs/build.sh" "$assets_dir/initramfs"
initrd="$assets_dir/initramfs/initramfs.cpio"
[[ -s "$initrd" ]] || { echo "build-iso-online: missing $initrd" >&2; exit 1; }
version="$(sed -n 's/^pkgver=//p' "$root/repos/packaging/PKGBUILD" | head -1)"
[[ -n "$version" ]] || version="0.1.0"

live_kbi="$assets_dir/kavrion-live.efi"
rm -f -- "$live_kbi"
bash "$root/repos/tests/qemu/build-kbi.sh" "$kernel_efi" "$initrd" "$live_kbi" >/dev/null
normalize_pe "$live_kbi" || { echo "build-iso-online: could not normalize PE timestamp of $live_kbi" >&2; exit 1; }
[[ -s "$live_kbi" ]] || { echo "build-iso-online: missing $live_kbi" >&2; exit 1; }

export KAVRION_KERNEL_EFI="$kernel_efi"
export KAVRION_ONLINE_KERNEL_EFI="$kernel_efi"
export KAVRION_ONLINE_INITRAMFS="$initrd"
export KAVRION_ONLINE_KBI="$live_kbi"
export KAVRION_ONLINE_VERSION="$version"
export XPM_BIN="$xpm_bin"
export XPKG_BIN="$xpkg_bin"
export XPM_AUR_BIN="$xpm_aur_bin"

echo "== build X online ISO with mkxiso (Kavrion kernel; no local repo, no .xp packages)"
mkxiso_args=(
    --allow-rootless
    --source-date-epoch "$SOURCE_DATE_EPOCH"
    --cache-dir "$cache_dir"
    --kavrion-live
    --kavrion-kernel-efi "$live_kbi"
    --kavrion-initramfs "$initrd"
    -w "$work_dir"
    -o "$out"
)
if [[ -n "${KAVRION_ALA_DATE:-}" ]]; then
    mkxiso_args+=(--ala "$KAVRION_ALA_DATE")
fi
"$root/mkxiso/mkxiso" "${mkxiso_args[@]}" "$profile"

iso_version="$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y.%m.%d)"
iso=""
for candidate in \
    "$out/kavrion-${iso_version}-x86_64.iso" \
    "$out/kavrion-full-${iso_version}-x86_64.iso"; do
    if [[ -s "$candidate" ]]; then
        iso="$candidate"
        break
    fi
done
if [[ ! -s "$iso" ]]; then
    iso="$(find "$out" -maxdepth 1 -type f -name "kavrion-*-${iso_version}-*.iso" -print -quit)"
fi
[[ -n "$iso" && -s "$iso" ]] || { echo "build-iso-online: no ISO produced under $out" >&2; exit 1; }
printf 'ISO: %s\n' "$iso"
printf 'SHA256: %s\n' "$(sha256sum "$iso" | cut -d' ' -f1)"
