# WD My Cloud EX2 Gen1 — Debian NAS

A small Debian 12 armhf NAS for the WD My Cloud EX2 Gen1 (Marvell Armada 370,
512 MB RAM, no NEON). The stock U-Boot and NAND kernel stay in place; a NAND
"appliance" boots the first valid USB root filesystem it finds and hands off to
systemd. No serial console and no SSH key are needed in normal use.

## Start here

- `docs/INSTALL-START-HERE.md` — newbie install and first boot.
- `docs/START-PL.md` — Polish quick start.
- `docs/RESCUE.md` — setup mode, backchannel and boot status.
- `docs/RECOVERY.md` — serial/TFTP last-resort recovery for the seller.
- `docs/HARDWARE-DIAGNOSTICS.md` — USB3/PCIe diagnostics and the no-kernel overlay path.

## Release image

Download the flashable .img and its `.sha256` from the
[latest release](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/latest)
and verify the digest before writing it to a USB stick. The current source
rootfs is published as `wd-release-final-20261118T013725Z.tar.xz` for rebuilds
and the web installer; the golden builder can emit a flashable .img and an
optional `.7z` from it.

## Default credentials — change before exposing

| Service | Default |
|---|---|
| SSH / Linux / rescue | `root` / `wdnas2026` |
| Samba share `nas` | `nas` / `1234` |
| FileBrowser `:8080` | `admin` / `WdNas2026Admin` |
| AdGuard Home `:3000` | `admin` / `WdNasGuard2026` |
| Storage manager / service API | `admin` / `WdNasControl2026` |
| Transmission `:9091` | `nas` / `1234` |
| Copyparty `:3923` (on demand) | `nas` / `1234` |

Navidrome, Glances, Syncthing, CUPS, minidlna and NFS have no shipped web
password; create or restrict their logins before exposing the NAS. The same
table is shown on the device at `/help.html` and in `docs/SECURITY.md`.

The first kernel/U-Boot flash is seller-side and may need serial once. After
that, replacing or cloning the USB root filesystem needs no serial and no key.

## Boot contract

Any ext4 flash drive with the golden rootfs unpacked at the top level is valid
if it has:

- `/etc/debian_version`
- an executable `/sbin/init`
- `/lib/modules/6.12.117-wdnas`
- an `/etc/fstab` with no identity-based root line (the boot manager fixes old
  images automatically)

The boot manager chooses the candidate with `/etc/wd/boot-priority=1`, otherwise
the first device by name. UUID, PARTUUID and labels are informational only.

## Repository layout

| Path | What it is |
|---|---|
| `rescue/` | NAND appliance, boot validation, backchannel, setup UI |
| `scripts/` | golden build, portable fstab helper, offline stick preparation |
| `web/` | dashboard Storage page and storage API |
| `docs/` | product documentation |
| `dts/upstream/` | board DTS patch and submission notes |

## Limits

- 512 MB RAM; no NEON; keep on-demand apps modest.
- USB3 enumeration on this board can be sensitive to cold/warm resets. See
  `docs/HARDWARE-DIAGNOSTICS.md` if no USB device appears.
- Password root login is convenient for a newbie but must not be exposed to
  the internet.
