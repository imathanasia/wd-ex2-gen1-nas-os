#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
BUILD="$ROOT/scripts/wd-build-overlay"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
BIN=$TMP/bin
CALLS=$TMP/calls
OUT=$TMP/uRamdisk-overlay
mkdir -p "$BIN"
: > "$CALLS"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -x "$BUILD" ] || fail "overlay builder is not executable"
[ -x "$ROOT/scripts/wd-pcie-diag" ] || fail "pcie diagnostic is not executable"

for name in cpio gzip; do
  cat > "$BIN/$name" <<EOF
#!/bin/sh
echo "$name \$*" >> "$CALLS"
cat
EOF
  chmod +x "$BIN/$name"
done
cat > "$BIN/mkimage" <<EOF
#!/bin/sh
echo "mkimage \$*" >> "$CALLS"
while [ \$# -gt 0 ]; do
  case "\$1" in
    -d) cp "\$2" "$OUT"; shift 2 ;;
    *) shift ;;
  esac
done
EOF
chmod +x "$BIN/mkimage"

PATH="$BIN:$PATH" sh "$BUILD" --out "$OUT" || fail "overlay build failed"
[ -s "$OUT" ] || fail "overlay output empty"
grep -q 'rescue/wd-root-probe' "$OUT" || fail "overlay missing root probe"
grep -q '^mkimage ' "$CALLS" || fail "mkimage not called"

if PATH=/usr/bin:/bin sh "$BUILD" --out "$TMP/no-mkimage" >/dev/null 2>&1; then
  if command -v mkimage >/dev/null 2>&1; then :; else fail "build succeeded without mkimage"; fi
fi

echo "PASS: overlay builder"
