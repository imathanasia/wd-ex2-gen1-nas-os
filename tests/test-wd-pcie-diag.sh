#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
DIAG="$ROOT/scripts/wd-pcie-diag"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "$TMP/pci/0000:00:01.0" "$TMP/pci/0000:00:02.0" "$TMP/usb" "$TMP/pinctrl"
printf '0x11ab\n' > "$TMP/pci/0000:00:01.0/vendor"
printf '0x6710\n' > "$TMP/pci/0000:00:01.0/device"
printf '2.5 GT/s PCIe\n' > "$TMP/pci/0000:00:01.0/current_link_speed"
printf '1\n' > "$TMP/pci/0000:00:01.0/current_link_width"
printf '0x11ab\n' > "$TMP/pci/0000:00:02.0/vendor"
printf '0x6710\n' > "$TMP/pci/0000:00:02.0/device"
printf '2.5 GT/s PCIe\n' > "$TMP/pci/0000:00:02.0/current_link_speed"
printf '1\n' > "$TMP/pci/0000:00:02.0/current_link_width"
mkdir -p "$TMP/usb/usb1" "$TMP/usb/usb2" "$TMP/usb/1-0:1.0"
printf 'pin mpp60 (gpio): device 0000:00:01.0\n' > "$TMP/pinctrl/pinmux-pins"
printf 'major minor #blocks name\n\n   8 0 312571224 sda\n' > "$TMP/partitions"

cat > "$TMP/devmem2" <<'EOF'
#!/bin/sh
echo "Read at address 0xF1041A04 (0xb6f00000): 0x00000001"
EOF
chmod +x "$TMP/devmem2"

OUT=$(
  WD_PCI_DEVICES="$TMP/pci" WD_USB_DEVICES="$TMP/usb" \
  WD_PINMUX_FILE="$TMP/pinctrl/pinmux-pins" WD_PROC_PARTITIONS="$TMP/partitions" \
  WD_DEVMEM2="$TMP/devmem2" sh "$DIAG"
) || fail "diagnostic exited non-zero"

echo "$OUT" | grep -q 'PCIe link 0' || fail "missing PCIe port report: $OUT"
echo "$OUT" | grep -q '2.5 GT/s PCIe' || fail "missing link speed: $OUT"
echo "$OUT" | grep -q 'link_down=1' || fail "missing link-down decode: $OUT"
echo "$OUT" | grep -q 'mpp60' || fail "missing pinmux: $OUT"
echo "$OUT" | grep -q 'usb1' || fail "missing USB devices: $OUT"
echo "$OUT" | grep -q 'sda' || fail "missing block devices: $OUT"

echo "PASS: pcie diagnostics"
