# Last-resort recovery

Serial/TFTP is needed once for a first install on a stock box, and afterwards
only if the NAND kernel or boot manager was damaged. Normal ownership, stick
replacement and recovery use the web UI and backchannel instead. The one-time
JP2 wiring, PCB photos and U-Boot flash steps are in
[INSTALL-START-HERE.md](INSTALL-START-HERE.md#first-install-on-a-stock-box-one-time-serial).

## Files and downloads

- Latest release: flashable .img + checksum (preferred end-user download):
  https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/latest
- Source rootfs tarball (`wd-release-final-20261118T013725Z.tar.xz`) is for
  rebuilds and the web installer, not for direct USB writing.
- Newbie install guide: [INSTALL-START-HERE.md](INSTALL-START-HERE.md)
- USB preparation script: [wd-prepare-stick](../scripts/wd-prepare-stick)
- Golden image builder: [wd-build-golden-rootfs](../scripts/wd-build-golden-rootfs)
- Boot validation helper: [wd-root-probe](../rescue/wd-root-probe)

## When to use

- The NAND kernel or boot manager is missing or corrupt.
- No USB device appears after a cold power cycle and a second port test.
- The boot manager never starts and `:8098/status.json` is unreachable.

## Serial

Use a 3.3 V USB-UART adapter on JP2: pin 1 TX, pin 2 GND, pin 5 RX.

At 115200 8N1, interrupt U-Boot. To boot the NAND appliance manually:

```text
setenv bootargs console=ttyS0,115200 ubi.mtd=4 root=ubi0:rootfs rootfstype=ubifs init=/init rw panic=10
setenv bootcmd run wdnandos
saveenv
run wdnandos
```

The shipped default should already be `bootcmd=run wdnandos`. Do not replace it
with a kernel command line that pins one flash drive.

## TFTP

Keep a verified NAND backup before any write. Restore only the image you
intend to change, verify readback, and never write mtd6.

## USB3 enumeration notes

The EX2 Gen1 uses a Renesas/NEC D720202 on PCIe. Community reports describe
cold/warm reset sensitivity and firmware-file naming (`renesas_usb_fw.mem`).
No published source gives the exact PERST/CLKREQ GPIO mapping for this board.
Test cold power, a different port and a USB2 stick before changing device tree
or kernel configuration.

Do not treat a missing USB device as a rootfs problem: the boot manager will
report `no-block-devices` when this happens.
