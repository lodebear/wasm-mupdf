#!/usr/bin/env bash
# Cross-compile MuPDF's mutool to a wasm32-wasip2 component with wasi-sdk 35.
# Uses the OS=wasi branch added to Makerules. Bundled third-party libs; no X11/GLUT/threads.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"   # mupdf checkout root
OUT="$HERE/build/wasm"
: "${WASI_SDK_PATH:?Set WASI_SDK_PATH to wasi-sdk 35}"
export WASI_SYSROOT="${WASI_SYSROOT:-$HERE/../wasi-libc/sysroot-wasip2}"

# 1. Host-side generate (font + cmap C sources). Required before any cross-compile.
echo "=== make generate (host) ==="
make -C "$HERE" -j"${JOBS:-8}" generate

# 2. Cross-compile for wasm32-wasip2. Neutralize host pkg-config so nothing host leaks in.
echo "=== make OS=wasi (cross) ==="
export PKG_CONFIG_LIBDIR=/nonexistent
make -C "$HERE" -j"${JOBS:-8}" build=release OS=wasi

mkdir -p "$OUT"
BIN="$(find "$HERE/build" -type f -name mutool -path '*wasi*' | head -1)"
cp "$BIN" "$OUT/mutool.wasm"
echo "built: $BIN -> $OUT/mutool.wasm"
echo "size: $(du -h "$OUT/mutool.wasm" | cut -f1)"
echo "magic: $(xxd -l8 "$OUT/mutool.wasm" | awk '{print $2$3$4$5}')  (component=0061736d0d000100)"
wasm-tools validate --features all "$OUT/mutool.wasm" && echo VALIDATE_OK
