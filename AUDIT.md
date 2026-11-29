# Audit — 2026-11-29

## Current state

- Live NAS booted from the golden USB root under kernel `6.12.117-wdnas`.
- Boot manager handed off correctly; USB3 endpoint appeared (`xhci-pci-renesas 0000:01:00.0`).
- Password SSH works after host keys were generated on the live box (`root` / `wdnas2026`).
- Web UI is reachable on port 80; `lighttpd` and `wd-control` are active.
- `/wd-state/boot-state.json` reports `status=ok`.
- No image or NAND write is in progress.
- Incomplete `.img` artifact was removed from the hypervisor.

## Confirmed mismatches found and fixed

- Dashboard had raw text links before `</body>`; replaced with a real `NAS tools`
  card and a Storage tile. The dashboard source is now `web/index.html` and is
  staged by `wd-stage-assets`, not injected as text.
- Dashboard still showed an 8081 Toggles tile; replaced with Storage manager.
- Live help page was old and had `root/1234`, hardcoded IP, hardcoded 320 GB
  disks, and irrelevant NAND-backup guidance. Replaced with a current help page
  using the live hostname, current credentials, and no shell execution.
- Recovery page had "Do not guess URLs"; replaced with professional wording.
- Release links now use `/releases/latest`; direct asset links remain as fallback.
- `EX2-Gen1-v1` markers changed to `EX2-Gen1-v2` in live-facing pages.
- Golden builder now forces root ownership of archive contents.
- Golden image now stages a first-boot SSH host-key service so SSH works after
  a fresh boot without serial intervention.
- NFS2ROOT mitigation (`vers4.1=n`, `vers4.2=n`) is staged into golden images.

## Known/external limitations

- NAND kernel/U-Boot were not changed. The NAND appliance image is not flashed;
  the new boot-manager code is in the repo and can be tested via RAM overlay.
- `nfs-server` is inactive on the live box because no `LABEL=nas` data disk is
  attached. This is expected in the current test topology.
- `exim4`, `fail2ban` and `nftables` were failed on the live box and are now
  disabled in repo staging and on the live system. `transmission-daemon`,
  `minidlna` and `navidrome` are active after ownership/config fixes.
- Hardware Pass 2 (second stick, no serial, cold boot) remains unfinished.
- The planned end-user artifact is a flashable .img (optionally `.7z`) with a
  checksum; it is deferred until the release gate is signed off. No CPU-heavy
  rebuild should run during audit.

## Verification

All 22 test scripts pass on `main` at this audit point. Syntax checks and live
endpoint checks passed for `/`, `/help.html`, `/storage.html`, `/recovery.html`,
`/cgi-bin/storage.cgi`, `/v3.css`, `/deck.js`, `/signal-field.js`, `/icons.svg`
and `/status.json`.

## UI v3 addition

An Operations deck was added as a client-side-only layer: service orbit,
capacity dial, locally tracked signal history, and a small raw-WebGL signal
field inside the deck with CSS/reduced-motion fallbacks. It uses no CDN, no
external fonts, no framework, and no server-side code. The deck is linked from
the topbar; Storage/Recovery/Help pages now share the same token set and nav.
Design notes: `docs/design/2026-11-29-ui-v3.md`.

## Process correction

The earlier half-checked state came from running catalog review, code review and
live UI review as separate threads without folding each finding into the same
test gate. From now on, any review finding must be represented by a test before
it is considered done.
