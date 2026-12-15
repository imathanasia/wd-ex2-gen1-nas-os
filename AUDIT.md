# Audit — 2026-11-29

## Current state

- Live NAS booted from the golden USB root under kernel `6.12.117-wdnas`.
- Boot manager handed off correctly; USB3 endpoint appeared (`xhci-pci-renesas 0000:01:00.0`).
- Password SSH works after host keys were generated on the live box (`root` / `wdnas2026`).
- Web UI is reachable on port 80; `lighttpd` and `wd-control` are active.
- `/wd-state/boot-state.json` reports `status=ok`.
- No image or NAND write is in progress.
- Incomplete `.img` artifact was removed from the build host.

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

All 30 test scripts pass on `main` at this audit point. Syntax checks and live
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

## Storage page theme fix (2026-11-29, resumed session)

- User reported `/storage.html` still not fixed. Live and repo hashes were
  identical, so the defect was in CSS, not deployment: `web/v3.css` had dark
  tokens in `:root` but no body background or colour for subpages.
- Added scoped `body.v3-subpage` base, explicit `color-scheme` tokens and a
  theme toggle persisted through `localStorage.wd-theme`. The dashboard body
  is deliberately not scoped.
- Added `tests/test-subpage-theme.sh` before marking the fix done. Suite is
  now 25/25 passing; stale "23 test scripts" wording was corrected in
  `AUDIT.md`, `docs/PRODUCTION-RUNBOOK.md` and the audit/doc-sync tests.
- Synced the two changed files to the NAS with a timestamped backup and
  verified live hashes and a headless screenshot.
- The live box still runs golden `20261129T025327Z` without the HEAD service
  fixes; Hardware Pass 2 remains open. No `.img` built, no device written.

## Navigation and credentials audit (2026-11-29)

- User reported inconsistent nav placement. Replaced the custom right-aligned
  help topbar and per-page ad-hoc nav markup with one shared `.wdnav` in
  `web/v3.css`, used on storage, recovery and help: brand left, the same four
  pills next to it, one active marker, optional theme control on the right.
  Regression test: `tests/test-nav-structure.sh`.
- User reported missing Transmission login in help and asked what other
  defaults are missing. Live config audit found Copyparty `nas`/`1234` was
  undocumented as well. One complete credentials table now appears in
  `web/help.html`, `README.md` and `docs/SECURITY.md`, including services
  that ship without a web login. Regression test:
  `tests/test-credentials-doc.sh`.
- Changes synced to the NAS with backups in `/var/www/homer/.bak-20261129-nav/`;
  live hashes match repo, and headless screenshots confirm the layout.
- Suite now 28/28 passing. Tests and docs were re-audited after each change.

## fstab data-mount timeout (2026-11-29 cold boot)

- Cold boot exposed `Core service down 5/6` and boot signal `2 degraded`:
  `/srv/nas` never mounted because `md0` assembles at ~20 s while fstab gave
  up at 10 s, leaving `nfs-server` dead. Raised the timeout to 60 s in all
  builders, installer, storage API, tests and docs; added
  `tests/test-fstab-timeout.sh`.
- Live repair verified: `/dev/md0` mounted on `/srv/nas`, NFS active, zero
  inactive critical units. Storage CGI synced with a backup.
- No packages were updated anywhere; AdGuard Home remains `v0.107.80`.

## Request coverage re-audit (2026-11-29)

| Request | Status |
|---|---|
| Finish the stalled `PRODUCTION-RUNBOOK.md` task | Done; complete and ready to track. |
| No image build or device write before acceptance | Held until explicit go; then only approved targets. |
| Keep notes constantly and report what remains | Done in `NOTES.md`, `STATUS.md`, this audit. |
| Sync web changes to the NAS for live checking | Done repeatedly with backups, hashes, screenshots. |
| Fix `/storage.html` | Done: dark subpage base, theme persisted, regression test. |
| Unify navigation across pages | Done: shared left-aligned brand + pills on all subpages. |
| Complete default-credentials list | Done: help, README and SECURITY table, regression test. |
| Re-audit when nearly ready | Done after every change; 28/28 tests, endpoints and hashes. |
| Research online if stuck | Not needed; diagnosis came from local evidence. |
| Check for package updates | Done: `apt list --upgradable` = 0; AdGuard unchanged. |
| Reboot / cold boot the NAS | Warm reboot by us; cold boot by owner. |
| Serial diagnostics | Used read-only via build host `/dev/ttyUSB0`. |
| Write 128 GB + two 4 GB sticks with the same image | 128 GB written, resized, verified. 4 GB written by owner from LAN-served image; awaiting confirmation. |
| Serve image over LAN | Done from the build host (`:8123`); server stopped after download. |
| Push to GitHub | Auth verified, local ahead 33; commit/push awaiting explicit go. |
| Owner screenshots for GitHub | Pending; live pages ready. |
| NAND overlay RAM test | Not performed; not required because no NAND flash is planned. |
| Final power-down | Pending physical action by owner. |

Critical current finding: the NAS was booted from an old 3.8 GB stick (golden
`20261129T025327Z`) rather than the new Transcend 128 GB stick, which explains
failed SSH/NFS/Transmission/minidlna. The correct stick must be inserted and
cold booted before final signoff.

## README banner and gallery restored (2026-11-29)

- User wanted the repository landing page to look like the old one (commit
  `2f08abc`): top banner plus a screenshot gallery, not plain text.
- Refreshed the published `docs/banner.png` to EX2-Gen1-v2 with a
  `v3 UI + OPS DECK` badge (source HTML stays local-only by `.gitignore`);
  rebuilt `README.md` with the banner, a four-image
  live gallery, badges, start-here links, release image, the full credentials
  table, boot contract, layout, limits and licence.
- Installed live captures in `docs/screenshots/` as `dashboard.png`,
  `storage.png`, `help.png` and `recovery.png`. Deck/mobile captures can be
  added later without changing the layout.
- Added `tests/test-readme-gallery.sh` so banner, gallery and every referenced
  screenshot must exist; suite is 29/29.

## First-install serial documentation restored (2026-11-29)

- User pointed out that a stock EX2 Gen1 still needs serial **once** for the
  first NAND kernel flash, and the previous release had that walkthrough with
  PCB photos. The current guide had reduced this to "seller-side; see RECOVERY".
- Restored a complete first-install section in `docs/INSTALL-START-HERE.md`:
  required hardware, JP2 location, the four tracked reference images
  (`serial-three-wires.png`, `jp2-location.png`, `gisab-jp2-crop.png`,
  `jp2-wiring.png`), pinout with pin 3 unconnected, terminal setup on three OSes,
  `Marvell>>` prompt, one-command-at-a-time TFTP/NAND flash for mtd1 and the
  fallback slot, and an explicit no-PARTUUID/no-mtd0/no-mtd6 rule.
- Image credit and Apache-2.0 licence stay in `docs/IMAGE-CREDITS.md`.
  `RECOVERY.md`, `PRODUCTION-RUNBOOK.md` and `README.md` now agree that serial
  is a one-time first-install step and only later a last resort.
- `tests/test-first-install-docs.sh` enforces the section, every image, the
  credit, the cross-links and the runbook wording. Suite is 30/30.

## Handoff cleanup (2026-11-29)

- Owner closed the project and asked for temp/build junk to be removed while
  keeping everything needed for a future rebuild. See `docs/REBUILD-STATE.md`.
- The final golden tarball, its digest/report, the 6.12 kernel config and the
  recorded image/7z digests now live in this repository folder (`build/`,
  `logs/`). Generated `.img`/`.7z`, superseded golden trees, staging copies and
  preview servers were deleted from build host after the digests were preserved.
- `/tmp` on both local host and build host is clear of WD project files; no preview servers
  or loop devices remain. No device was powered, replugged or written.
