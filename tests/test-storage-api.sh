#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
API="$ROOT/web/api/storage"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PART=$TMP/partitions
MD=$TMP/mdstat
MOUNTS=$TMP/mounts
JOBS=$TMP/storage-jobs.json
BIN=$TMP/bin
CALLS=$TMP/calls
: > "$CALLS"
mkdir -p "$BIN"

cat > "$PART" <<'EOF'
major minor  #blocks  name
   7        0          0 loop0

   8        0  312571224 sda
   8        1  312568832 sda1
   8       16    3908608 sdb
   8       17    3907584 sdb1
EOF
printf 'Personalities : [raid1]\nmd0 : active raid1 sda1[0] sdb1[1] [U_]\n' > "$MD"
: > "$MOUNTS"
: > "$JOBS"

cat > "$BIN/smartctl" <<'EOF'
#!/bin/sh
[ "${WD_SMARTCTL_FAIL:-0}" = 1 ] && { echo "Smartctl open device: /dev/sda failed: Permission denied"; exit 1; }
echo "SMART OK"
EOF
chmod +x "$BIN/smartctl"

AUTH="Basic $(printf 'admin:WdNasControl2026' | base64 | tr -d '\n')"
export PATH="$BIN:$PATH"
export WD_STORAGE_TEST=1
export WD_PROC_PARTITIONS="$PART"
export WD_PROC_MDSTAT="$MD"
export WD_PROC_MOUNTS="$MOUNTS"
export WD_STORAGE_JOBS="$JOBS"
export WD_STORAGE_FSTAB="$TMP/fstab"
export WD_DIAG_JSON="$TMP/diag.json"
printf '{"disks":[{"dev":"sda","health":"PASSED"}]}\n' > "$WD_DIAG_JSON"
: > "$WD_STORAGE_FSTAB"
make_stub() {
  name=$1
  body=$2
  cat > "$BIN/$name" <<EOF
#!/bin/sh
echo "$name \$*" >> "$CALLS"
$body
EOF
  chmod +x "$BIN/$name"
}
make_stub mount 'exit 0'
make_stub mdadm 'exit 0'
export WD_ROOT_DEVICE=/dev/sda
PASS=0

fail() { echo "FAIL: $*" >&2; exit 1; }
[ -x "$API" ] || fail "storage CGI is not executable"

get() {
  OUT=$(REQUEST_METHOD=GET QUERY_STRING= HTTP_AUTHORIZATION="${1:-}" sh "$API" 2>&1) || true
}
post() {
  OUT=$(printf '%s' "$1" | REQUEST_METHOD=POST QUERY_STRING= HTTP_AUTHORIZATION="$2" sh "$API" 2>&1) || true
}

get ''
echo "$OUT" | grep -q 'Status: 401 Unauthorized' || fail "no-auth GET did not send 401: $OUT"
echo "$OUT" | grep -q 'WWW-Authenticate' || fail "no-auth GET missing WWW-Authenticate: $OUT"
PASS=$((PASS + 1))

get "$AUTH"
echo "$OUT" | grep -q '"disks"' || fail "report missing disks: $OUT"
echo "$OUT" | grep -q '"raid"' || fail "report missing raid: $OUT"
echo "$OUT" | grep -q '"free_kib"' || fail "report missing free_kib: $OUT"
echo "$OUT" | grep -q '"raid":"\[U_' || fail "RAID state not derived from mdstat: $OUT"
echo "$OUT" | grep -q '"smart":"SMART OK"' || fail "SMART status not reported: $OUT"
if echo "$OUT" | grep -q '"disks":","\|"disks":",'; then fail "disk list has a leading comma: $OUT"; fi
PASS=$((PASS + 1))

post 'action=format-data&device=/dev/sdb' "$AUTH"
echo "$OUT" | grep -q '400' || fail "missing confirmation accepted: $OUT"
PASS=$((PASS + 1))

post 'action=format-data&device=/dev/nvme0n1&confirm=ERASE' "$AUTH"
echo "$OUT" | grep -q '400' || fail "nvme device accepted: $OUT"
PASS=$((PASS + 1))

: > "$CALLS"
post 'action=format-data&device=/dev/sdb&confirm=ERASE' "$AUTH"
echo "$OUT" | grep -q '"job_id"' || fail "job id missing: $OUT"
[ -s "$JOBS" ] || fail "job not recorded in backchannel"
grep -q '^mount ' "$CALLS" || fail "format-data did not mount /srv/nas"
grep -q 'LABEL=nas /srv/nas' "$WD_STORAGE_FSTAB" || fail "format-data did not update fstab"
PASS=$((PASS + 1))

post 'action=format-data&device=/dev/sda&confirm=ERASE' "$AUTH"
echo "$OUT" | grep -q '400' || fail "root disk accepted for format: $OUT"
PASS=$((PASS + 1))

: > "$CALLS"
post 'action=create-raid1&device=/dev/sdb,/dev/sdc&confirm=ERASE' "$AUTH"
grep -q '^mdadm .* /dev/sdb /dev/sdc' "$CALLS" || fail "RAID1 arguments not split: $(cat "$CALLS")"
PASS=$((PASS + 1))

WD_SMARTCTL_FAIL=1 get "$AUTH"
echo "$OUT" | grep -q '"smart":"PASSED"' || fail "SMART fallback to diag.json failed: $OUT"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
