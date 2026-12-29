#!/usr/bin/env bash
# Compatibility entry point: X full is now built as an online-only ISO.
# No prebuilt target image, local package repository or vendored package is
# embedded; the live medium downloads official packages with xpm/xpm-aur.
set -euo pipefail
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec "$script_dir/build-iso-online.sh" "$@"
