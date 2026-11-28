# Rescue and backchannel

Setup mode is a small BusyBox appliance rooted in NAND UBIFS. It starts HTTP on
`:80`, a read-only status channel on `:8098`, and password-only Dropbear SSH.

## Backchannel contract

`http://<nas>:8098/status.json` returns:

```json
{
  "schema": "wd-backchannel/1",
  "host": "wdmycloud",
  "mode": "setup|appliance|normal",
  "stage": "probe|handoff|pending|ok|failed|ready",
  "kernel": "6.12.117-wdnas",
  "boot": {
    "mode": "appliance|setup|normal",
    "stage": "pending|ok|failed",
    "selected": "/dev/sdb1",
    "reason": "ok|no-valid-root|wrong-modules|missing-init|boot-failed-3x"
  },
  "boot.candidates": "list of validated candidates",
  "boot.selected": "chosen device",
  "boot.reason": "why this state was reached",
  "ssh": {"auth": "password", "root_login": "enabled"},
  "storage": {"root": "...", "md0": "...", "mtd": 8, "usb_devices": 4}
}
```

The dotted names `boot.candidates`, `boot.selected` and `boot.reason` are the
documented path names used by scripts and support staff; the JSON nests them
under `boot`.

Endpoints: `/status.json`, `/disks.txt`, `/install.state`, `/log`, `/health`.

## Security

- SSH uses a documented password (`root` / `wdnas2026`), no key required.
- The web installer and storage API use `admin` / `WdNasControl2026`.
- There is no bearer token. Keep setup ports on a trusted LAN.
- Change all defaults before exposing the NAS to the internet.

## Boot state

Before handoff the appliance writes `pending` to `/wd-state/boot-state.json`.
A service in the installed OS writes `ok` after `multi-user.target`. Three
pending boots force setup mode with `boot.reason=boot-failed-3x`, so a blinking
LED becomes a readable reason instead of a silent failure.

## Hardware notes

The USB3 controller is a Renesas/NEC uPD720202 on PCIe. Relevant upstream and
vendor material:

- Linux xHCI Renesas firmware loader:
  https://lwn.net/Articles/815821/
- uPD72020x firmware tool: https://github.com/open-astro/uPD72020x
- Renesas support RSS thread on reset sequencing and firmware:
  https://community.renesas.com/analog-products/f/interface/59125/upd720202---not-correctly-initializing-at-boot-but-firmware-update-working-and-manual-driver-binding-working-as-well/rss?ContentTypeId=0

No EX2 Gen1-specific PERST GPIO mapping has been published. Do not guess it.
