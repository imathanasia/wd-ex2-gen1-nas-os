# Hardware diagnostics — remaining blockers

This document records the diagnostic path for the two remaining blockers:
missing USB3 enumeration and rebuilding the appliance without a kernel source.

## USB3 / PCIe

The Renesas/NEC uPD720202 is a PCIe endpoint (`1912:0015`) behind a Marvell
`11ab:6710` root port. The observed failure is that the root port trains at
2.5 GT/s x1 but no `1912:0015` endpoint appears. Rescan and
`reset_subordinate` do not recover it.

Run the read-only diagnostic on the NAS:

```sh
scripts/wd-pcie-diag
```

It dumps:
- each PCI device, vendor/device and link speed/width;
- `PCIE_STAT` bit 0 (`link_down`) for both ports via `devmem2`;
- relevant MPP pinmux lines (13, 53, 56, 59, 60, 62);
- USB devices and block devices.

Interpretation:
- `link_down=1` → link-level failure: check PERST/CLKREQ and power sequencing.
- Endpoint present with all-FF config → device held in reset or clock absent.
- Endpoint present with valid ID but no driver → firmware/driver binding issue.
- No `1912:0015` at all → firmware is not the first problem.

Known hardware precedent: Buffalo LS421DE (same SoC and D720202) needs:

```dts
&pciec {
  status = "okay";
  pinctrl-0 = <&pmx_pcie>;
  pinctrl-names = "default";
  pcie@1,0 { status = "okay"; num-lanes = <1>; };
};
&pinctrl {
  pmx_pcie: pmx-pcie {
    marvell,pins = "mpp56", "mpp60";
    marvell,function = "pcie";
  };
};
```

Our EX2 DTS currently enables both ports but has no PCIe pinctrl/reset node.
MPP56 and MPP60 are currently used for SATA2 power and UART1, so do not apply
this blindly. A GPIO-driven PERST alternative is
`reset-gpios = <&gpio1 28 GPIO_ACTIVE_LOW>` if MPP60 is wired to reset.

Kernel parameters worth testing after link-level causes are cleared:
`pcie_aspm=off` and `usbcore.autosuspend=-1`.

Firmware `renesas_usb_fw.mem` must be available to the kernel before root
mount if the chip has no valid SPI ROM. It is not relevant while the endpoint
is absent from the PCI bus.

## USB2 fallback

Both SoC USB controllers are EHCI (USB2 only). A USB2 flash drive in a port
routed to `usb@50000` or `usb@51000` avoids the D720202 entirely. Confirm with:

```sh
cat /sys/bus/usb/devices/usb*/maxspeed
```

If 480M appears on an external port, that is the safest setup/install path.

## Appliance rebuild without kernel source

The extracted `linux-6.12.117` tree is missing. Helpers can still be tested by
an external initramfs overlay:

```sh
scripts/wd-build-overlay --out /tmp/uRamdisk-overlay
```

TFTP RAM test (no NAND write):

```text
tftp 0xa00000 uImage-known-good
tftp 0xf00000 uRamdisk-overlay
setenv bootargs console=ttyS0,115200 panic=10
bootm 0xa00000 0xf00000
```

The external initramfs is unpacked after the built-in one and overwrites the
staged helper files. Only flash after this RAM boot succeeds.

Never write mtd0 or mtd6. Keep `nand-backup/` and its SHA-256 manifest.

## Still open

- Exact EX2 Gen1 PERST/CLKREQ GPIO mapping is unpublished.
- No hardware Pass 2 record exists until a second flash drive boots without
  serial.
- `docs/VERIFICATION.md` tracks this status honestly.
