# Release gate — WD My Cloud EX2 Gen1 v2

Status: **open**. No final `.img` may be built, published, or written to USB
until every item below is checked and the user has explicitly approved release.

## User requirements (as stated)

- Production-ready, newbie-friendly NAS. No serial in normal ownership.
- Any flash drive with the correct files must boot; no UUID/PARTUUID binding.
- Golden release should be a single flashable .img, optionally `.7z`, with
  checksum. Tarball remains the source rootfs for rebuilds/installer.
- Two 4 GB disks are attached to the build host for final writing, but writing
  happens only after the checklist is agreed.
- Web UI must look finished and coherent, not work-in-progress.
- Recovery page must link directly to the project and latest release; no guessed
  URLs. Direct asset links may remain as a fallback.
- Local assets only: no CDN. Client-side rendering/WebGL is acceptable if it is
  local, guarded, and does not cost server CPU.
- Help page must show live host/IP, current credentials, and no irrelevant
  internal backup warnings.
- Storage manager must be approachable, with clear empty states and real
  confirmations for destructive actions.
- Research online in parallel when blocked, including proxies/Wayback.
- Keep extensive notes; every review finding must become a test before done.

## Functional gates

- [x] Golden rootfs contains portable fstab and deterministic credentials.
- [x] Boot manager validates candidates and publishes boot state.
- [x] Password SSH works; first-boot host key service is staged.
- [x] NFS2ROOT mitigation staged (`vers4.1=n`, `vers4.2=n`).
- [x] Golden builder forces root ownership of archive contents.
- [x] Transmission/minidlna/navidrome service ownership and config fixes baked into image.
- [x] Fresh golden rebuilt from current HEAD on build host and staged-file verified
      (`wd-golden-20261129T153115Z.tar.xz`, 2026-11-29).
- [x] `md0` mount timeout raised from 10s to 60s after cold boot exposed a
      race; live `/srv/nas` mounted and all critical units active. Final
      golden must be rebuilt with this fix.
- [x] `.img` builder works with real `sfdisk`/`losetup` and produces a
      verified `.img` + `.7z` (`wd-ex2-release.img`, 2026-11-29).
- [x] v2.0.0 release published to GitHub as EX2-Gen1-v2 (2026-12-15):
      golden tarball `wd-golden-20261129T163740Z.tar.xz` + sha256 + builder
      report, with Hardware Pass 2 flagged open in the release notes.
- [x] Flashable image rebuilt from the exact golden tarball on `build host`
      (2026-12-15) and attached compressed as `wd-ex2-release.img.xz`
      (369,998,648 bytes, sha256
      `c47867af73320fc010bdd79ba3022c1b646894796d5b7f0ee918b540f4b20bce`;
      rebuilt raw `.img` sha256 `5d4a55b7…`, digests/rebuild in
      `docs/REBUILD-STATE.md`). Raw `.img` exceeds GitHub's 2 GiB asset
      limit, hence `.xz`.
- [ ] Hardware Pass 2: cold boot from a freshly written stick with no serial.
- [ ] NAND appliance overlay tested; NAND flash only after explicit approval.

## UI gates

- [x] v3 tokens, local icons, Operations deck, raw WebGL signal field exist.
- [x] Deck has a visible in-page entry and is integrated into the main layout.
- [x] WebGL loop stops when deck is closed; reduced-motion respected.
- [x] Service orbit shows all services and history records non-OK transitions.
- [x] Storage page uses `.img` wording, empty states, and safe confirmations.
- [x] Storage page renders with the shared dark tokens on the live box
      (theme regression test added; live hashes and screenshot verified).
- [x] Shared left-aligned brand + pill nav on every subpage; regression test
      and screenshots verified.
- [x] Complete default-credentials table in `/help.html`, README and SECURITY
      doc, including services with no shipped password; regression test added.
- [x] Live host/IP used instead of hardcoded addresses.
- [x] No CDN, no external fonts, no runtime remote assets.
- [x] Pico CSS: borrow only `color-scheme`/token patterns; no vendored framework.

## Documentation gates

- [x] `.img` is primary in README, INSTALL, RECOVERY, USB checklist, STATUS, AUDIT.
- [x] Tarball is documented as source rootfs, not the end-user download.
- [x] Recovery links use `/releases/latest`; direct links only as fallback.
- [x] `docs/UI.md` matches current dashboard (Storage, not Toggles).
- [x] `docs/design/2026-11-29-ui-v3.md` matches actual WebGL decision.
- [x] Release-gate notes updated after final audit.

## Research conclusions to preserve

- No public EX2 Gen1 PERST/CLKREQ GPIO mapping found. Renesas docs confirm
  PONRSTB/PERSTB sequencing and firmware naming `renesas_usb_fw.mem`.
  Round-2 sharpening (D15): mainline pwrctrl binding documents
  `pci1912,0015` (uPD720202) but the driver matches only `0014` — bare
  PCIe node stays correct for EX2 today.
- Builtin Renesas xHCI probes before rootfs; current config has
  `CONFIG_EXTRA_FIRMWARE=""` (D17). The `renesas_usb_fw.mem` blob
  (13,012 B, `0x55aa`, sha256 `177560c2…`) is now obtained and verified
  locally (Renesas package via AUR `upd72020x-fw`; not in linux-firmware
  or Debian — D19) and kept gitignored under `imports/renesas/`.
  Embedding it + kernel rebuild is prepared but not applied.
  `CONFIG_USB_UAS` is likewise unset (storage path still works).
- Mainline DTS submission is two patches (D18): binding enum
  `wd,my-cloud-ex2` addition first, then the DTS; `nand-keep-config`
  needs no binding work. Hold until owner approves mailing-list sends.
- Same-SoC Buffalo LS421DE needs MPP56/60 PCIe pinmux; EX2 uses those for
  SATA power/UART, so do not apply blindly.
- External initramfs overlay via U-Boot `bootm kernel ramdisk` is viable and
  avoids kernel rebuild; not yet tested on hardware.
- Pico CSS v2.1.1 is MIT and safe but archived; borrow patterns, not 81 KiB CSS.
- Awwwards/Codrops ideas worth translating: design tokens, native dialog, sticky
  tables, empty states, container queries, tabular numerals, reduced motion.
  Avoid WebGL libraries, scrolljacking, CDN fonts, and JS mouse tilt.
- USB Image Tool from alexpage.de can write `.img` on Windows; it does not
  grow partitions.

## Final release procedure (when gate is open)

1. Run all tests and syntax checks.
2. Build `.img` from verified golden tarball on build host.
3. Verify `.img` SHA-256 and staged file list.
4. Write one disk at a time with confirmed device path.
5. Cold-boot NAS from newly written stick; verify no serial needed.
6. Verify web UI, SSH password, Storage, Recovery, services, boot state.
7. Record hashes and results in `docs/VERIFICATION.md`.
