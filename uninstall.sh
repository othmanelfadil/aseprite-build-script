#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
source "$SCRIPT_DIR/lib/skia.sh"

PREFIX="${PREFIX:-$HOME/.local/share/aseprite-installer}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
ASSUME_YES=0
PURGE=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --purge) PURGE=1; shift ;;
        --prefix) PREFIX="${2:?--prefix requires a value}"; shift 2 ;;
        -y|--yes) ASSUME_YES=1; shift ;;
        -h|--help) echo "Usage: ./uninstall.sh [--purge] [--prefix <dir>] [-y]"; exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
done
export ASSUME_YES

PREFIX="$(abs_path "$PREFIX")"
BIN_DIR="$(abs_path "$BIN_DIR")"

if [[ ! -d "$PREFIX" && ! -L "$BIN_DIR/aseprite" ]]; then
    log_warn "nothing found to uninstall at $PREFIX or $BIN_DIR/aseprite"
    exit 0
fi

confirm "remove aseprite installed via this installer ($PREFIX)?" || die "aborted"

bin="$BIN_DIR/aseprite"
if bin_is_ours "$bin" "$PREFIX"; then
    rm -f "$bin"
elif [[ -e "$bin" || -L "$bin" ]]; then
    log_warn "leaving $bin alone, it wasn't installed by this script"
fi

desktop_file="$HOME/.local/share/applications/aseprite.desktop"
if grep -qsF "$bin" "$desktop_file"; then
    rm -f "$desktop_file" "$HOME/.local/share/icons/hicolor/256x256/apps/aseprite.png"
fi

if [[ -d "$PREFIX/versions" ]]; then
    rm -rf "$PREFIX/versions"
fi
rm -f "$PREFIX/installed-ref" "$PREFIX/install.log"

if [[ "$PURGE" == "1" ]]; then
    rm -rf "$PREFIX/src"
    for link in "$HOME"/deps/skia-*; do
        if [[ -L "$link" && "$(readlink "$link")" == "$SKIA_CACHE_DIR"/* ]]; then
            rm -f "$link"
        fi
    done
    rm -rf "$SKIA_CACHE_DIR"
    rmdir "$(dirname "$SKIA_CACHE_DIR")" 2>/dev/null || true
fi

rmdir "$PREFIX" 2>/dev/null || true

log_ok "uninstalled"
