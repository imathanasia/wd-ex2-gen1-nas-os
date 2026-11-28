#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
PROBE="$ROOT/rescue/wd-root-probe"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
KERNEL=6.12.117-wdnas
PASS=0

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

make_root() {
  d=$1
  mkdir -p "$d/etc" "$d/sbin" "$d/lib/modules/$KERNEL"
  echo 12 > "$d/etc/debian_version"
  printf '#!/bin/sh\nexit 0\n' > "$d/sbin/init"
  chmod +x "$d/sbin/init"
  : > "$d/lib/modules/$KERNEL/modules.dep"
  echo 'LABEL=nas /srv/nas ext4 defaults,nofail 0 2' > "$d/etc/fstab"
}

make_root "$TMP/valid"
OUT=$(sh "$PROBE" --root "$TMP/valid" --kernel "$KERNEL") || fail "valid probe exited non-zero"
echo "$OUT" | grep -q '"valid":true' || fail "valid probe did not report valid=true: $OUT"
echo "$OUT" | grep -q '"fstab":"portable"' || fail "valid probe did not report portable fstab: $OUT"
PASS=$((PASS + 1))

mkdir -p "$TMP/no-init/etc" "$TMP/no-init/lib/modules/$KERNEL"
echo 12 > "$TMP/no-init/etc/debian_version"
: > "$TMP/no-init/lib/modules/$KERNEL/modules.dep"
OUT=$(sh "$PROBE" --root "$TMP/no-init" --kernel "$KERNEL" && exit 1 || true)
echo "$OUT" | grep -q '"reason":"missing-init"' || fail "missing-init reason wrong: $OUT"
PASS=$((PASS + 1))

mkdir -p "$TMP/wrong-modules/etc" "$TMP/wrong-modules/sbin" "$TMP/wrong-modules/lib/modules/5.10.0"
echo 12 > "$TMP/wrong-modules/etc/debian_version"
printf '#!/bin/sh\n' > "$TMP/wrong-modules/sbin/init"
chmod +x "$TMP/wrong-modules/sbin/init"
: > "$TMP/wrong-modules/lib/modules/5.10.0/modules.dep"
OUT=$(sh "$PROBE" --root "$TMP/wrong-modules" --kernel "$KERNEL" && exit 1 || true)
echo "$OUT" | grep -q '"reason":"wrong-modules"' || fail "wrong-modules reason wrong: $OUT"
PASS=$((PASS + 1))

make_root "$TMP/plain"
make_root "$TMP/priority"
mkdir -p "$TMP/priority/etc/wd"
echo 1 > "$TMP/priority/etc/wd/boot-priority"
OUT=$(sh "$PROBE" --root "$TMP/plain" --root "$TMP/priority" --kernel "$KERNEL") || fail "multi probe exited non-zero"
echo "$OUT" | grep -q "\"selected\":\"$TMP/priority\"" || fail "priority candidate did not win: $OUT"
PASS=$((PASS + 1))

make_root "$TMP/no-mutate"
echo 'UUID=stale / ext4 defaults 0 1' > "$TMP/no-mutate/etc/fstab"
OUT=$(sh "$PROBE" --root "$TMP/no-mutate" --kernel "$KERNEL") || fail "no-mutate probe exited non-zero"
awk '$2 == "/" { found=1 } END { exit(found ? 0 : 1) }' "$TMP/no-mutate/etc/fstab" \
  || fail "probe mutated candidate fstab during validation"
PASS=$((PASS + 1))

mkdir -p "$TMP/with space"
make_root "$TMP/with space"
OUT=$(sh "$PROBE" --root "$TMP/with space" --kernel "$KERNEL") || fail "space probe exited non-zero"
echo "$OUT" | grep -q '"valid":true' || fail "space path not handled: $OUT"
PASS=$((PASS + 1))

make_root "$TMP/plain2"
make_root "$TMP/priority2"
mkdir -p "$TMP/priority2/etc/wd"
echo 1 > "$TMP/priority2/etc/wd/boot-priority"
echo 'UUID=stale / ext4 defaults 0 1' > "$TMP/priority2/etc/fstab"
OUT=$(sh "$PROBE" --root "$TMP/plain2" --root "$TMP/priority2" --kernel "$KERNEL") || fail "state probe exited non-zero"
echo "$OUT" | grep -q "\"selected\":\"$TMP/priority2\"" || fail "priority2 not selected: $OUT"
echo "$OUT" | grep -q '"fstab":"needs-fix"' || fail "fstab state not from selected candidate: $OUT"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
