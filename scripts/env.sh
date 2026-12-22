#!/usr/bin/env bash
# Source this file to use the pinned rustup toolchain in the current shell.
#   source scripts/env.sh
export PATH="$HOME/.cargo/bin:$PATH"

_kavrion_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd)"
export KAVRION_WORKSPACE="${KAVRION_WORKSPACE:-$(cd -- "$_kavrion_script_dir/.." && pwd)}"
export KAVRION_META_DIR="${KAVRION_META_DIR:-$KAVRION_WORKSPACE/.local/kernel-meta}"
export KAVRION_MKXISO_DIR="${KAVRION_MKXISO_DIR:-$KAVRION_WORKSPACE/mkxiso}"
unset _kavrion_script_dir
