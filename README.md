![WD My Cloud EX2 Gen1 — modern NAS](docs/banner.png)

# WD My Cloud EX2 Gen1 — Debian NAS

A small Debian 12 armhf NAS for the WD My Cloud EX2 Gen1 (Marvell Armada 370,
512 MB RAM, no NEON). The stock U-Boot and NAND kernel stay in place; a NAND
"appliance" boots the first valid USB root filesystem it finds and hands off to
systemd. No serial console and no SSH key are needed in normal use.

Build **EX2-Gen1-v2** · kernel **6.12.117-wdnas** · portable flashable .img ·
host-agnostic web UI.

## Screenshots

| | |
|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Storage manager](docs/screenshots/storage.png) |
| ![Help and default logins](docs/screenshots/help.png) | ![Recovery and downloads](docs/screenshots/recovery.png) |

Captured from live pages. No login screens, no CDN, no remote fonts and no
server-side rendering.

## Start here

- `docs/INSTALL-START-HERE.md` — newbie install and first boot; includes the
  one-time JP2 serial wiring, PCB photos and U-Boot steps for a stock box.
- `docs/START-PL.md` — Polish quick start.
- `docs/RESCUE.md` — setup mode, backchannel and boot status.
- `docs/RECOVERY.md` — serial/TFTP last-resort recovery for the seller.
- `docs/HARDWARE-DIAGNOSTICS.md` — USB3/PCIe diagnostics and the no-kernel overlay path.
- `docs/PRODUCTION-RUNBOOK.md` — reproduce, verify and write a release image.

## Release image

Download the flashable .img and its .sha256 from the
[latest release](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/latest)
and verify the digest before writing it to a USB stick. The current source
rootfs is published as `wd-release-final-20261118T013725Z.tar.xz` for rebuilds
and the web installer; the golden builder can emit a flashable `.img` and an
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
password. The same table is on the device at `/help.html` and in
`docs/SECURITY.md`; `docs/INSTALL-START-HERE.md` repeats it for new owners.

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
Data mounts use `LABEL=nas` with a 60 s device timeout so a slow RAID1 assembly
cannot leave `/srv/nas` unmounted.

## Repository layout

| Path | What it is |
|---|---|
| `rescue/` | NAND appliance, boot validation, backchannel, setup UI |
| `scripts/` | golden build, portable fstab helper, offline stick preparation |
| `web/` | dashboard, Storage page, Help, Recovery and storage API |
| `docs/` | product documentation, design notes and screenshots |
| `dts/upstream/` | board DTS patch and submission notes |

## Limits

- 512 MB RAM; no NEON; keep on-demand apps modest.
- USB3 enumeration on this board can be sensitive to cold/warm resets. See
  `docs/HARDWARE-DIAGNOSTICS.md` if no USB device appears.
- Password root login is convenient for a newbie but must not be exposed to
  the internet.
- No NAND flash is needed for normal ownership; the final image is written to
  USB. NAND kernel/U-Boot remain untouched.

## License

Custom build by ImAthanasia — github.com/ImAthanasia. Installed third-party
packages retain their own licenses; they are not vendored.
