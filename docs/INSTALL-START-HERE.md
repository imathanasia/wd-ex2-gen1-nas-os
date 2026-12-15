# Start here — WD My Cloud EX2 Gen1

This guide covers both ownership states:

- **Stock EX2 Gen1 (first install):** a 3.3 V serial adapter and U-Boot are
  needed **once** to place the custom kernel in NAND. After that, every OS
  install, replacement and recovery is USB-only.
- **Box already running this project:** skip the first-install section, write
  the flashable `.img` to a USB stick, insert it and power on. No serial and no
  SSH key are needed.

This is for **Gen1 only** (board RD-88F6710 "KingsCanyon", Armada 370, 512 MB
RAM). EX2 Ultra is a different board with a different pinout.

## First install on a stock box (one-time serial)

The stock WD web updater only accepts WD-signed firmware, so it cannot install
this unsigned kernel. Serial access is required for the first NAND flash.

### What you need

- A **3.3 V TTL USB-UART adapter** (CH340, CP2102 or FTDI). Not RS232, not 5 V.
- Three Dupont jumper wires; if JP2 is unpopulated, a 5-pin 2.54 mm header and
  solder, or wires soldered directly to pads 1, 2 and 5.
- A small Phillips screwdriver, a verified NAND backup, and a TFTP host holding
  the unified `uImage` for kernel `6.12.117-wdnas`.
- The flashable `.img` and its `.sha256` from the latest release.

**Back up data before opening the case. Disassembly and NAND writes can brick
the device. Do not power the NAS while wiring the serial header.**

![Only three wires](images/serial-three-wires.png)

### Find JP2 and wire it

JP2 is a 5-pin 2.54 mm header on the **back of the PCB**, opposite the CPU,
near the SATA connector for disk 1. Many boards leave it unpopulated.

![JP2 board location](images/jp2-location.png)

![JP2 on a real EX2 Gen1 board](images/gisab-jp2-crop.png)

The real-board photo is cropped from gisab/WDMC-Ex2 (Apache-2.0); see
`docs/IMAGE-CREDITS.md`. The location diagram is a drawing, not a photo —
compare it with the board before soldering.

![JP2 wiring](images/jp2-wiring.png)

| JP2 pad | Board signal | USB-UART adapter |
|---|---|---|
| 1 | TX | RX |
| 2 | GND | GND |
| 3 | 3.3 V | **leave unconnected** |
| 4 | no pin | nothing |
| 5 | RX | TX |

Only three wires: TX, GND and RX; cross TX and RX. Pin 3 must stay unconnected
because the adapter supplies its own 3.3 V. Reverse-side solder pads are an
alternative when no header is fitted: tin pads 1, 2 and 5 and check with a
multimeter that no two wires short before powering on.

### Open a serial terminal

Linux: add the user to `dialout`, log out and in, then `screen /dev/ttyUSB0 115200`.
Windows: PuTTY on the COM port from Device Manager.
macOS: `screen /dev/cu.usbserial-* 115200`.

Settings: **115200, 8N1, no parity, no flow control**. Keep the terminal open,
power on the NAS and press `1` repeatedly at the autoboot prompt to reach
`Marvell>>`.

### Flash the kernel once

From `Marvell>>`, with a TFTP server on your LAN (example address
`192.168.1.10` below — substitute your server's address) and the NAS at
`192.168.1.22`, send **one command at a time** and wait for each to finish.
U-Boot queues serial input, so pasting the whole block corrupts commands.
Use the byte count printed by `tftp` for `<size-hex>`; never guess it.

```text
setenv serverip 192.168.1.10
setenv ipaddr 192.168.1.22
tftp 0xa00000 uImage-wd-612-final
nand erase 0x500000 0x500000
nand write 0xa00000 0x500000 <size-hex>
nand erase 0xdd00000 0x500000
nand write 0xa00000 0xdd00000 <size-hex>
saveenv
```

`0x500000` is mtd1 (the kernel) and `0xdd00000` is the fallback copy. Never
write mtd0 (U-Boot) or mtd6 (stock config). Keep the saved U-Boot environment;
if it was lost, restore it from `docs/RECOVERY.md` and never pin the root by
UUID or PARTUUID — the boot contract is device-name independent.

If no USB root is found after the flash, the NAND boot manager starts setup
mode and serves the installer on port 80.

## Prepare the OS stick

### Fast path — stream a disk image

The end-user artifact is the flashable .img; the tarball is only the source
rootfs used to build it or feed the web installer. Build once on a Linux
computer with root rights:

```sh
scripts/wd-build-stick-image \
  --tarball /absolute/path/wd-golden-<stamp>.tar.xz \
  --out wd-ex2-golden-4g.img --size 3G
```

This writes a 3 GiB MBR/ext4 image labelled `rootfs`, containing the golden
rootfs with root-owned files, a portable `/etc/fstab`, the documented password
and the first-boot services. The `.img` and its optional `.7z` archive are
digest-verified. Write the whole disk in one stream:

```sh
sudo dd if=wd-ex2-golden-4g.img of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

On Windows, USB Image Tool from https://www.alexpage.de can write these `.img`
files directly. Select the whole USB disk, not a partition, and confirm the
device before writing.

Do not point this at a disk containing data you need. To use a larger disk,
grow the partition and filesystem after writing:

```sh
sudo parted /dev/sdX resizepart 1 100%
sudo resize2fs /dev/sdX1
```

### Option A — offline script on a Linux computer

Download from [the v1.0.0 release](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/tag/v1.0.0) the asset and checksum. Use [releases/latest](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/latest) if a newer image is published:

```sh
wget https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/download/v1.0.0/wd-release-final-20261118T013725Z.tar.xz
wget https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/download/v1.0.0/wd-release-final-20261118T013725Z.tar.xz.sha256
```

For the **web installer**, copy both files to a FAT32/ext4 stick and rename
them to `rootfs.tar.xz` and `rootfs.tar.xz.sha256`. The installer searches for
those names. For the offline script, keep the release names and use the paths
shown below.

Then prepare the stick:

```sh
scripts/wd-prepare-stick --device /dev/sdX \
  --tarball /absolute/path/wd-release-final-20261118T013725Z.tar.xz \
  --confirm ERASE
```

Keep the `.sha256` sidecar next to the tarball; it is required. The script
refuses mounted devices, RAID members, NVMe names and wrong arguments.
 It wipes 2 MiB, creates one MBR ext4 partition labelled `rootfs`,
unpacks the golden image, rewrites `/etc/fstab`, sets the documented root
password and verifies free space. The filesystem UUID is printed only for
diagnostics; nothing in the boot path depends on it.

### Option B — unpack by hand

1. Format the stick as MBR with one ext4 partition labelled `rootfs`.
2. Extract the golden tarball to the partition root:
   `tar -xf wd-golden-<stamp>.tar.xz -C /mnt/stick`.
3. Ensure `/etc/debian_version`, `/sbin/init` and
   `/lib/modules/6.12.117-wdnas` exist.
4. Remove any identity-based `/` line from `/etc/fstab` (filesystem UUID,
   partition UUID or label). The boot manager also repairs old images.
5. Unmount the stick and insert it into the NAS.

An 8 GB stick is recommended. A 4 GB stick works only if the script's free
space check passes.

## 2. Boot

Power on. The NAND appliance waits for block devices, validates candidates and
boots the chosen one. Open `http://<nas>/` in a browser.

If nothing appears, open `http://<nas>:8098/status.json`. Read `boot.reason`,
`boot.candidates` and `boot.selected`. These say whether a stick was found,
rejected or selected.

## 3. First login

| Service | Address | User | Password |
|---|---|---|---|
| Dashboard | `http://<nas>/` | — | — |
| SSH | port 22 | `root` | `wdnas2026` |
| FileBrowser | `:8080` | `admin` | `WdNas2026Admin` |
| AdGuard Home | `:3000` | `admin` | `WdNasGuard2026` |
| Storage manager | `/storage.html` | `admin` | `WdNasControl2026` |
| Transmission | `:9091` (on demand) | `nas` | `1234` |
| Copyparty | `:3923` (on demand) | `nas` | `1234` |

Navidrome, Glances, Syncthing, CUPS, minidlna and NFS have no shipped web
password; set or restrict their logins before exposing the NAS. The full,
always-current table is on the device at `/help.html`, and the same list is in
`README.md` and `docs/SECURITY.md` in the repository.

Change these before exposing the NAS to the internet. The login MOTD repeats
this warning.

## 4. Add data storage

Open `/storage.html`. It lists disks, RAID state, SMART and free space. Use
"Format a data disk" for an unused disk (ext4 `LABEL=nas`), "Create RAID1" for
two unused disks, or "SMART check" for a read-only health check. Destructive
actions require the admin password and the typed word `ERASE`.

## 5. Replacing the stick

Power off, replace the stick with another one prepared the same way, power on.
No identifier change is needed. If two valid sticks are inserted, the one
with `/etc/wd/boot-priority=1` wins; otherwise the first by device name wins.

## Troubleshooting

- `boot.reason: no-valid-root` — no stick passed marker validation. Re-check
  `/etc/debian_version`, `/sbin/init` and modules.
- `boot.reason: no-block-devices` — no USB/SATA device appeared. Try a cold
  power cycle and another port; see `docs/RECOVERY.md`.
- SSH password rejected — the image was copied from an old live system. Use a
  golden image or `scripts/wd-prepare-stick`, which sets the password.
- Serial/TFTP is a last resort only and is documented in `docs/RECOVERY.md`.
