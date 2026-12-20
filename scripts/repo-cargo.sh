#!/usr/bin/env bash
# Run cargo for a tool checkout under repos/ (xpm, xpkg, xpm-aur).
#
# The kernel workspace replaces crates.io with its vendored kernel sources in
# .cargo/config.toml. Running cargo from a neutral directory with an explicit
# manifest keeps xpm/xpkg/xpm-aur on the normal registry cache without changing
# their structure or the kernel workspace.
set -euo pipefail

repo="${1:-}"
case "$repo" in
    xpm|xpkg|xpm-aur) ;;
    *)
        echo "usage: scripts/repo-cargo.sh <xpm|xpkg|xpm-aur> <cargo args...>" >&2
        exit 2
        ;;
esac
shift

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
manifest="$root/repos/$repo/Cargo.toml"
[[ -f "$manifest" ]] || {
    echo "repo-cargo: missing $manifest" >&2
    exit 2
}

if [[ -f "$root/scripts/env.sh" ]]; then
    # shellcheck disable=SC1091
    source "$root/scripts/env.sh"
fi

# Keep the pinned workspace toolchain even though cargo runs from /tmp.
if [[ -z "${RUSTUP_TOOLCHAIN:-}" && -f "$root/rust-toolchain.toml" ]]; then
    channel="$(sed -n 's/^[[:space:]]*channel[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$root/rust-toolchain.toml" | head -1)"
    if [[ -n "$channel" ]]; then
        export RUSTUP_TOOLCHAIN="$channel"
    fi
fi

cd /tmp
subcommand="${1:-}"
[[ -n "$subcommand" ]] || {
    echo "repo-cargo: missing cargo subcommand" >&2
    exit 2
}
shift
exec cargo "$subcommand" --manifest-path "$manifest" "$@"
