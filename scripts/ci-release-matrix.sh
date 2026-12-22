#!/usr/bin/env bash
# Release validation matrix for the Kavrion workspace.
#
# Runs host gates (fmt, clippy workspace/UEFI, tests), packaging/tool tests
# (kernel-packaging, xpm, xpkg, xpm-aur, mkxiso), builds the release ESP, runs
# the TCG smokes (poll, filemap, pty/ptyjob when the dynamic closure is in the
# initramfs, and matrix-smoke.sh with fixture-safe flags), and runs the KVM
# release smokes when /dev/kvm and cache/f6/arch-rootfs.img are available.
#
# Usage: scripts/ci-release-matrix.sh
#
# Env:
#   DIST=1                 also run CARGO_NET_OFFLINE=true cargo xtask dist --release
#   FULL=1                 full TCG matrix options (SMP/KMA/NVMe/xHCI/e1000e/IOMMU/AML)
#                          and SECUREBOOT/TPM default to 1
#   SECUREBOOT=1           run secureboot-smoke.py on KVM when its tools exist
#   TPM=1                  run tpm-smoke.py on KVM when swtpm exists
#   LOG_DIR=DIR            default cache/logs/release-matrix-<timestamp>
#   TIMEOUT=SECONDS        TCG smoke timeout (default 120)
#   KVM_TIMEOUT=SECONDS    F6 container and Mesa timeout (default 300)
#   KVM_LOGIN_TIMEOUT=...  F6 serial login timeout (default 900)
#   MESA_TIMEOUT=...       default KVM_TIMEOUT
#   WAYLAND_TIMEOUT=...    default 300
#   SB_TIMEOUT=...         default 90
#   TPM_TIMEOUT=...        default 90
#   ROOTFS_IMG=PATH        default cache/f6/arch-rootfs.img
#   ROOTFS_BUS=NAME        default virtio
#   SKIP_ROOTFS=1          skip F6/Mesa/Wayland rootfs smokes
#   SCREENSHOT=0|1         matrix-smoke.sh screenshot flag (default 0)
#
# The script never runs git and never requires sudo. It writes one log per step
# into LOG_DIR, prints a PASS/FAIL/SKIP summary and exits nonzero on failure.

set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$script_dir/.." && pwd)"
cd "$root"

if [[ -f "$root/scripts/env.sh" ]]; then
  # shellcheck disable=SC1091
  source "$root/scripts/env.sh"
fi

DIST="${DIST:-0}"
FULL="${FULL:-0}"
SECUREBOOT="${SECUREBOOT:-$([[ "$FULL" == "1" ]] && echo 1 || echo 0)}"
TPM="${TPM:-$([[ "$FULL" == "1" ]] && echo 1 || echo 0)}"
TIMEOUT="${TIMEOUT:-120}"
KVM_TIMEOUT="${KVM_TIMEOUT:-300}"
KVM_LOGIN_TIMEOUT="${KVM_LOGIN_TIMEOUT:-900}"
MESA_TIMEOUT="${MESA_TIMEOUT:-$KVM_TIMEOUT}"
WAYLAND_TIMEOUT="${WAYLAND_TIMEOUT:-300}"
SB_TIMEOUT="${SB_TIMEOUT:-90}"
TPM_TIMEOUT="${TPM_TIMEOUT:-90}"
ROOTFS_BUS="${ROOTFS_BUS:-virtio}"
SKIP_ROOTFS="${SKIP_ROOTFS:-0}"
SCREENSHOT="${SCREENSHOT:-0}"

timestamp="$(date +%Y%m%d-%H%M%S)"
if [[ -n "${LOG_DIR:-}" ]]; then
  log_dir="$LOG_DIR"
else
  log_dir="$root/cache/logs/release-matrix-$timestamp"
fi
if [[ "$log_dir" != /* ]]; then
  log_dir="$root/$log_dir"
fi
mkdir -p "$log_dir"

if [[ -n "${ROOTFS_IMG:-}" ]]; then
  rootfs_img="$ROOTFS_IMG"
else
  rootfs_img="$root/cache/f6/arch-rootfs.img"
fi
if [[ "$rootfs_img" != /* ]]; then
  rootfs_img="$root/$rootfs_img"
fi

declare -a step_names=()
declare -a step_status=()
declare -a step_notes=()

record() {
  step_names+=("$1")
  step_status+=("$2")
  step_notes+=("${3:-}")
}

run_step() {
  local name="$1"
  shift
  local log="$log_dir/$name.log"
  printf '\n== %s ==\n' "$name"
  if "$@" 2>&1 | tee "$log"; then
    record "$name" PASS
  else
    record "$name" FAIL
  fi
  return 0
}

detect_ovmf() {
  if [[ -n "${OVMF_CODE:-}" && -n "${OVMF_VARS:-}" && -f "$OVMF_CODE" && -f "$OVMF_VARS" ]]; then
    return 0
  fi
  local pair code vars
  for pair in \
    "/usr/share/edk2/x64/OVMF_CODE.4m.fd:/usr/share/edk2/x64/OVMF_VARS.4m.fd" \
    "/usr/share/OVMF/OVMF_CODE_4M.fd:/usr/share/OVMF/OVMF_VARS_4M.fd" \
    "/usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd"; do
    code="${pair%%:*}"
    vars="${pair#*:}"
    if [[ -f "$code" && -f "$vars" ]]; then
      OVMF_CODE="$code"
      OVMF_VARS="$vars"
      export OVMF_CODE OVMF_VARS
      return 0
    fi
  done
  return 1
}

detect_ovmf || true

if [[ -f "$root/cache/tools/env.sh" ]]; then
  # shellcheck disable=SC1091
  source "$root/cache/tools/env.sh"
fi

resolve_tool() {
  local name="$1"
  if command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return 0
  fi
  local base
  for base in \
    "${SB_TOOLS_DIR:-}" \
    "$root/cache/tools/root/usr/bin" \
    "$root/cache/tools/root/bin" \
    "$root/cache/tools/root"; do
    if [[ -n "$base" && -x "$base/$name" ]]; then
      printf '%s\n' "$base/$name"
      return 0
    fi
  done
  return 1
}

# --- Host gates --------------------------------------------------------------

run_step fmt cargo fmt --check
run_step clippy-workspace cargo clippy --workspace --all-targets --offline -- -D warnings
run_step test-workspace cargo test --workspace --offline -- --test-threads=1

# --- Packaging, tools and ISO builder ----------------------------------------

if [[ -f repos/kernel-packaging/tests/run.sh ]]; then
  run_step kernel-packaging-tests bash repos/kernel-packaging/tests/run.sh
else
  record kernel-packaging-tests SKIP "repos/kernel-packaging/tests/run.sh missing"
fi

if [[ -f repos/xpm/Cargo.toml ]] && [[ -x scripts/repo-cargo.sh ]]; then
  run_step xpm-tests scripts/repo-cargo.sh xpm test -p xpm-core -p xpm --offline
else
  record xpm-tests SKIP "repos/xpm or scripts/repo-cargo.sh missing"
fi

if [[ -f repos/xpkg/Cargo.toml ]] && [[ -x scripts/repo-cargo.sh ]]; then
  run_step xpkg-tests scripts/repo-cargo.sh xpkg test --offline
else
  record xpkg-tests SKIP "repos/xpkg or scripts/repo-cargo.sh missing"
fi

if [[ -f repos/xpm-aur/Cargo.toml ]] && [[ -x scripts/repo-cargo.sh ]]; then
  run_step xpm-aur-tests scripts/repo-cargo.sh xpm-aur test --offline
else
  record xpm-aur-tests SKIP "repos/xpm-aur or scripts/repo-cargo.sh missing"
fi

if [[ -x mkxiso/tests/test.sh ]]; then
  run_step mkxiso-tests bash mkxiso/tests/test.sh
else
  record mkxiso-tests SKIP "mkxiso/tests/test.sh missing"
fi

run_step clippy-uefi \
  cargo clippy -p kernel --target x86_64-unknown-uefi --features uefi \
  --bin kernel-uefi --offline -- -D warnings
run_step image-release cargo xtask image --release --offline
image_status="${step_status[${#step_status[@]}-1]}"

if [[ "$DIST" == "1" ]]; then
  run_step dist env CARGO_NET_OFFLINE=true cargo xtask dist --release
else
  record dist SKIP "DIST=1 not set"
fi

setup_ok=1
if [[ "$image_status" == "PASS" && -f "$root/esp/EFI/BOOT/BOOTX64.EFI" && -f "$root/esp/EFI/BOOT/initramfs.cpio" ]]; then
  record esp-artifacts PASS
else
  if [[ "$image_status" == "PASS" ]]; then
    record esp-artifacts FAIL "ESP artifacts missing after image-release"
  else
    record esp-artifacts SKIP "image-release failed"
  fi
  setup_ok=0
fi

# --- TCG smokes --------------------------------------------------------------

cpio_file="$root/esp/EFI/BOOT/initramfs.cpio"
cpio_listing=""
if [[ -f "$cpio_file" ]]; then
  if command -v cpio >/dev/null 2>&1; then
    cpio_listing="$(cpio -it < "$cpio_file" 2>/dev/null || true)"
  elif command -v bsdcpio >/dev/null 2>&1; then
    cpio_listing="$(bsdcpio -it --quiet < "$cpio_file" 2>/dev/null || true)"
  fi
fi

has_cpio_entry() {
  local entry="$1"
  [[ -n "$cpio_listing" ]] || return 1
  grep -qxF -- "$entry" <<<"$cpio_listing" ||
    grep -qxF -- "./$entry" <<<"$cpio_listing"
}

has_closure() {
  local entry
  for entry in \
    usr/bin/bash \
    usr/bin/hello-dyn \
    usr/bin/cat \
    usr/bin/ls \
    usr/bin/head \
    lib64/ld-linux-x86-64.so.2 \
    usr/lib/libc.so.6 \
    usr/lib/libreadline.so.8 \
    usr/lib/libncursesw.so.6 \
    usr/lib/libcap.so.2; do
    has_cpio_entry "$entry" || return 1
  done
  return 0
}

run_tcg_smoke() {
  local name="$1"
  local script="$2"
  local timeout="$3"
  if [[ ! -f "$script" ]]; then
    record "$name" SKIP "script missing: $script"
    return 0
  fi
  run_step "$name" env ACCEL=tcg TIMEOUT="$timeout" \
    SERIAL_LOG="$log_dir/$name.serial.log" python3 "$script" esp
}

if [[ "$setup_ok" == "1" ]]; then
  run_tcg_smoke poll repos/kernel-tests/qemu/poll-smoke.py "$TIMEOUT"
  run_tcg_smoke filemap repos/kernel-tests/qemu/filemap-smoke.py "$TIMEOUT"

  if has_closure; then
    run_tcg_smoke pty repos/kernel-tests/qemu/pty-smoke.py "$TIMEOUT"
    run_tcg_smoke ptyjob repos/kernel-tests/qemu/ptyjob-smoke.py "$TIMEOUT"
  else
    record pty SKIP "dynamic closure missing in initramfs (cache/rootfs)"
    record ptyjob SKIP "dynamic closure missing in initramfs (cache/rootfs)"
  fi

  if [[ -f repos/kernel-tests/qemu/matrix-smoke.sh ]]; then
    matrix_args=(SCREENSHOT="$SCREENSHOT" KVM=0 TIMEOUT="$TIMEOUT" SERIAL_LOG="$log_dir/matrix-tcg.serial.log")
    if [[ "$FULL" == "1" ]]; then
      matrix_args+=(SMP=1 KMA=1 NVME=1 XHCI=1 E1000E=1 IOMMU=1 IOMMU_IR=1 AML=1)
    fi
    if ! has_closure; then
      matrix_args+=(DYN=0 BASH=0 PTY=0 PTYJOB=0 PTHREAD=0)
    fi
    if ! has_cpio_entry usr/bin/pthread; then
      matrix_args+=(PTHREAD=0)
    fi
    if ! has_cpio_entry bin/busybox; then
      matrix_args+=(ASH=0 OVERLAY=0 SIGNAL=0 FSMETA=0 NINEP=0 PERSIST=0 XPM=0 XPMNET=0 XPMAUR=0)
    fi
    if [[ ! -d "$root/cache/xpm/xpm-local" ]]; then
      matrix_args+=(XPM=0 XPMNET=0 XPMAUR=0)
    fi
    if [[ ! -d "$root/cache/rootfs" ]]; then
      matrix_args+=(GPG=0 TLS=0)
    fi
    run_step matrix-tcg env "${matrix_args[@]}" \
      bash repos/kernel-tests/qemu/matrix-smoke.sh esp
    if [[ -d "$root/target/kernel-tests" ]]; then
      mkdir -p "$log_dir/matrix-kernel-tests"
      cp -f "$root/target/kernel-tests/"*.log "$log_dir/matrix-kernel-tests/" 2>/dev/null || true
    fi
  else
    record matrix-tcg SKIP "matrix-smoke.sh missing"
  fi
else
  for name in poll filemap pty ptyjob matrix-tcg; do
    record "$name" SKIP "ESP not available"
  done
fi

# --- KVM release smokes ------------------------------------------------------

kvm_ready=0
if [[ -e /dev/kvm ]]; then
  if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    kvm_ready=1
  else
    record kvm-access FAIL "/dev/kvm is not readable/writable"
  fi
fi

if [[ "$kvm_ready" == "1" ]]; then
  skip_rootfs_flag=0
  case "${SKIP_ROOTFS}" in
    1|true|True|TRUE|yes) skip_rootfs_flag=1 ;;
  esac
  if [[ "$skip_rootfs_flag" == "1" ]]; then
    for name in f6-container f6-login mesa wayland; do
      record "$name" SKIP "SKIP_ROOTFS enabled"
    done
  elif [[ ! -f "$rootfs_img" ]]; then
    for name in f6-container f6-login mesa wayland; do
      record "$name" SKIP "rootfs image missing: $rootfs_img"
    done
  else
    if [[ "$setup_ok" == "1" ]]; then
      f6_script="$root/repos/kernel-tests/qemu/f6-rootfs-smoke.py"
      if [[ -f "$f6_script" ]]; then
        run_step f6-container env F6_SYSTEMD=1 ROOTFS_BUS="$ROOTFS_BUS" \
          ROOTFS_IMG="$rootfs_img" TIMEOUT="$KVM_TIMEOUT" ACCEL=kvm \
          SERIAL_LOG="$log_dir/f6-container.serial.log" \
          python3 "$f6_script" esp
        run_step f6-login env F6_SYSTEMD_NOCONTAINER=1 ROOTFS_BUS="$ROOTFS_BUS" \
          ROOTFS_IMG="$rootfs_img" TIMEOUT="$KVM_LOGIN_TIMEOUT" ACCEL=kvm \
          SERIAL_LOG="$log_dir/f6-login.serial.log" \
          python3 "$f6_script" esp
      else
        record f6-container SKIP "f6-rootfs-smoke.py missing"
        record f6-login SKIP "f6-rootfs-smoke.py missing"
      fi

      mesa_script="$root/repos/kernel-tests/qemu/mesa-smoke.py"
      if [[ -f "$mesa_script" ]]; then
        run_step mesa env ROOTFS_BUS="$ROOTFS_BUS" ROOTFS_IMG="$rootfs_img" \
          TIMEOUT="$MESA_TIMEOUT" ACCEL=kvm \
          SERIAL_LOG="$log_dir/mesa.serial.log" \
          python3 "$mesa_script" esp
      else
        record mesa SKIP "mesa-smoke.py missing"
      fi

      wayland_script="$root/repos/kernel-tests/qemu/wayland-smoke.py"
      if [[ -f "$wayland_script" ]]; then
        run_step wayland env ROOTFS_BUS="$ROOTFS_BUS" ROOTFS_IMG="$rootfs_img" \
          TIMEOUT="$WAYLAND_TIMEOUT" ACCEL=kvm \
          SERIAL_LOG="$log_dir/wayland.serial.log" \
          python3 "$wayland_script" esp
      else
        record wayland SKIP "wayland-smoke.py missing"
      fi
    else
      for name in f6-container f6-login mesa wayland; do
        record "$name" SKIP "ESP not available"
      done
    fi
  fi

  if [[ "$SECUREBOOT" == "1" ]]; then
    sb_script="$root/repos/kernel-tests/qemu/secureboot-smoke.py"
    sb_code="${SECBOOT_OVMF_CODE:-}"
    if [[ -z "$sb_code" ]]; then
      for candidate in \
        "/usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd" \
        "/usr/share/OVMF/OVMF_CODE_4M.secboot.fd" \
        "/usr/share/OVMF/OVMF_CODE.secboot.fd"; do
        if [[ -f "$candidate" ]]; then
          sb_code="$candidate"
          break
        fi
      done
    fi
    missing_sb_tools=""
    for tool in openssl sbsign sbverify virt-fw-vars; do
      if ! resolve_tool "$tool" >/dev/null 2>&1; then
        missing_sb_tools="$missing_sb_tools $tool"
      fi
    done
    if [[ ! -f "$sb_script" ]]; then
      record secureboot SKIP "secureboot-smoke.py missing"
    elif [[ -n "$missing_sb_tools" ]]; then
      record secureboot SKIP "missing tools:$missing_sb_tools"
    elif [[ -z "$sb_code" || ! -f "$sb_code" ]]; then
      record secureboot SKIP "Secure Boot OVMF firmware not found"
    elif [[ -z "${OVMF_VARS:-}" || ! -f "$OVMF_VARS" ]]; then
      record secureboot SKIP "OVMF_VARS not found"
    elif [[ "$setup_ok" != "1" ]]; then
      record secureboot SKIP "ESP not available"
    else
      mkdir -p "$log_dir/secureboot"
      run_step secureboot env ACCEL=kvm TIMEOUT="$SB_TIMEOUT" \
        OVMF_CODE="$sb_code" OVMF_VARS="$OVMF_VARS" \
        SB_WORK_DIR="$root/cache/sb" SB_LOG_DIR="$log_dir/secureboot" \
        python3 "$sb_script" esp
    fi
  else
    record secureboot SKIP "SECUREBOOT=1 not set"
  fi

  if [[ "$TPM" == "1" ]]; then
    tpm_script="$root/repos/kernel-tests/qemu/tpm-smoke.py"
    swtpm_bin="${SWTPM:-}"
    if [[ -n "$swtpm_bin" ]]; then
      if ! command -v "$swtpm_bin" >/dev/null 2>&1 && [[ ! -x "$swtpm_bin" ]]; then
        swtpm_bin=""
      fi
    else
      swtpm_bin="$(resolve_tool swtpm || true)"
    fi
    if [[ ! -f "$tpm_script" ]]; then
      record tpm SKIP "tpm-smoke.py missing"
    elif [[ -z "$swtpm_bin" ]]; then
      record tpm SKIP "swtpm not found"
    elif [[ "$setup_ok" != "1" ]]; then
      record tpm SKIP "ESP not available"
    elif ! has_cpio_entry bin/busybox; then
      record tpm SKIP "initramfs lacks bin/busybox"
    else
      mkdir -p "$log_dir/tpm"
      run_step tpm env ACCEL=kvm TIMEOUT="$TPM_TIMEOUT" SWTPM="$swtpm_bin" \
        TPM_WORK_DIR="$root/cache/sb" TPM_LOG_DIR="$log_dir/tpm" \
        python3 "$tpm_script" esp
    fi
  else
    record tpm SKIP "TPM=1 not set"
  fi
else
  kvm_skip_reason="no usable /dev/kvm"
  if [[ -e /dev/kvm ]]; then
    kvm_skip_reason="/dev/kvm not readable/writable"
  fi
  for name in f6-container f6-login mesa wayland; do
    record "$name" SKIP "$kvm_skip_reason"
  done
  if [[ "$SECUREBOOT" == "1" ]]; then
    record secureboot SKIP "$kvm_skip_reason"
  else
    record secureboot SKIP "SECUREBOOT=1 not set"
  fi
  if [[ "$TPM" == "1" ]]; then
    record tpm SKIP "$kvm_skip_reason"
  else
    record tpm SKIP "TPM=1 not set"
  fi
fi

# --- Summary -----------------------------------------------------------------

pass_count=0
fail_count=0
skip_count=0
printf '\n=== Release matrix summary ===\n'
for i in "${!step_names[@]}"; do
  name="${step_names[$i]}"
  status="${step_status[$i]}"
  note="${step_notes[$i]}"
  if [[ -n "$note" ]]; then
    printf '%-4s %-20s %s\n' "$status" "$name" "$note"
  else
    printf '%-4s %s\n' "$status" "$name"
  fi
  case "$status" in
    PASS) pass_count=$((pass_count + 1)) ;;
    FAIL) fail_count=$((fail_count + 1)) ;;
    SKIP) skip_count=$((skip_count + 1)) ;;
  esac
done
printf 'pass=%d fail=%d skip=%d\n' "$pass_count" "$fail_count" "$skip_count"
printf 'logs: %s\n' "$log_dir"

if (( fail_count > 0 )); then
  exit 1
fi
exit 0
