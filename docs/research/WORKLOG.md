# WORKLOG — dated operations (tail-read each session)

Append-only. Newest entries at the bottom.

## 2026-12-15 — research index + upstream mining + v2.0.0 intent

- Project reopened for documentation/release work only
  (no device power/write). Scope: structured research index, then
  v2.0.0 release.
- Verified GitHub state: only release v1.0.0 (2026-11-18); **zero PRs, zero
  issues, zero forks** on `imathanasia/wd-ex2-gen1-nas-os`. Nothing to answer.
- Parallel research tracks (chips/LKM, upstream PRs, indexing-method mining).
  Breakthroughs: PERST# = SoC `rstout` (MPP60), not a GPIO (D12); MCU is
  WT69P3 not WT6703 and it replies (D13); OpenWrt PR #26584 (Mirror Gen1 =
  EX2 Gen1 hardware) open with WT69P3 driver.
- Built `docs/research/` (STATE_SNAPSHOT, SYNTHESIS, DECISIONS D1–D14,
  SOURCES, LINK_INDEX, PROCESS, sub_chips, sub_upstream, sub_method).
- Posted Q1 to OpenWrt PR #26584 (lustmue): EX2-vs-Mirror
  identity + `marvell,nand-keep-config` on 6.12 (commit ce107713b722).
  Awaiting reply; update D14/WORKLOG when answered. Q2 (Raynal, Seagate
  keep-config) and Q3 (Clement/pwrctrl) held as drafts in `sub_upstream.md`
  — mailing lists, not GitHub; post only on explicit request.
- Published EX2-Gen1-v2 (v2.0.0) GitHub release: golden tarball
  `wd-golden-20261129T163740Z.tar.xz` + sha256 + builder report, notes
  linking this research index, Hardware Pass 2 flagged still-open
  (source-rootfs release; `.img` unchanged/digests kept).

## 2026-12-15 — round-2 snowball: pwrctrl verdict, WT69P3 audit, `.img.xz` shipped

- Flashable image attached (compressed) and a second
  research round reusing the "resume" breakthroughs. Parallel tracks:
  pwrctrl/PERST# deep-dive, WT69P3 driver + PR #26584 audit,
  DTS-submission-path + Renesas FW embedding.
- Verified load-bearing claims directly before writing conclusions:
  `generic.c:123` matches only `pci1912,0014`; binding
  `renesas,upd720201-pci.yaml` lists `0014`+`0015` with required supplies;
  code search `pci1912,0014` = 5 hits (3 qcom DTS), `0015` = binding only →
  **D15: pwrctrl cannot serve EX2's uPD720202 today; bare PCIe node stays.**
  PR #26584 head `b16250ee6948`, WT69P3 SYS command table + 300 ms ACK
  check, BKPepe `armada_thermal` zone note → **D16**. Config audit
  `EXTRA_FIRMWARE=""` + builtin Renesas, driver `0x55aa`/4–64 KiB checks →
  **D17 recipe ready, not applied** at that time (blob verified in D19). Binding enum lacks
  `wd,my-cloud-ex2`; NAND keep-config already `flag` in schema → **D18
  two-patch checklist**.
- Q1 status re-checked: still unanswered; last PR comment is ours
  (2026-12-15T06:48:28Z). Q2/Q3 remain drafts in `sub_upstream.md`
  (Q3 narrowed by D15).
- Archived copies retrieved for the remaining links (lore patch page,
  kernel.org firmware tree, Marvell support portal, Hynix datasheet,
  GitHub code search) — provenance in `LINK_INDEX.md`
  §"Archived local copies".
- Fate of the deleted `.img`: hunted locally and on `build host` (nothing found),
  then **rebuilt** on `build host` (`build-host`, `~/wd-imgbuild`)
  from the exact golden tarball via `scripts/wd-build-stick-image --size 3G`.
  Verified: label `rootfs`, file count 39487, fstab `nas` 60 s timeout.
  Rebuilt raw `.img` sha256 `5d4a55b7226ba4b4529be3e8f8ab316031b632628adbd74e40d179f1860f3557`
  (differs from deleted 2026-11-29 image `02faaf3b…` — nondeterministic
  filesystem metadata; do not confuse them).
- Compressed `xz -T0 -6` → `build/wd-ex2-release.img.xz` (369,998,648 B,
  sha256 `c47867af73320fc010bdd79ba3022c1b646894796d5b7f0ee918b540f4b20bce`)
  + `.sha256` sidecar locally; build-host scratch cleaned.
  Uploaded to EX2-Gen1-v2 via `gh release upload` — release now has 5 assets.
- Docs updated accordingly: DECISIONS D15–D18, `sub_chips.md` §6–8,
  `sub_upstream.md`, `SYNTHESIS.md`, `STATE_SNAPSHOT.md` addendum,
  `docs/REBUILD-STATE.md`, `docs/RELEASE-GATE.md`, release notes.
  Hardware Pass 2 remains the single open gate; no device operations.

## 2026-12-15 — round-3: archived copies received, Renesas blob source corrected (D19)

- Archived into gitignored `imports/`:
  Hynix `H27U2G8F2CTR.PDF` (sha256 `05ed8a49…cea7d`) and the lore page
  (sha256 `3fac783c…8839`). PDF Table 28 extracted (`sub_chips.md` §9):
  3.0 V ONFI mode-5 tRC/tWC 25 ns. Lore diff matches in-tree `ce107713b722`.
- The first-recorded #1 links were dead (kernel.org plain 404, Debian pool 404).
  Verified: linux-
  firmware `WHENCE` has no renesas entry (grep), Debian has no
  `firmware-renesas` package at all ("No such package") — both recorded
  claims corrected. Correct source found via AUR `upd72020x-fw` PKGBUILD
  sha512 chain (disroot tarball verified bit-exact); `UPDATE.mem` ==
  2.0.2.6 variant, 13,012 B, `0x55aa`, sha256 `177560c2…4f97`, saved to
  `imports/renesas/` (gitignored, custom license — not committed).
  D17 embedding input ready; applying still needs a kernel rebuild.
- Marvell 88F6710 hardware specifications archived in the following
  entry (D20). No device ops.

## 2026-12-15 — round-4: Marvell hardware specifications archived (D20)

- Archived `imports/marvell/88F6710-Hardware-Specifications-MV-S107978-00-RevG.pdf`
  (1,350,775 B, 164 pp, sha256 `277bd89fad1e4fd12073acfea326925b60e5f91d44786d8b8b3e4038c906f09c`;
  MV-S107978-00 Rev. G, 2014-04-03 Preliminary, gitignored/proprietary).
- Primary-source confirmations (`sub_chips.md` §12): `PCIe_RST_OUTn`
  output on MPP[60] (§7.3, Tables 17-18), hot reset via
  `conf_mstr_hot_reset`, `PCIe_CLKREQ0/1` MPP inputs; NAND AC minima
  Table 74 (tWC/tRC 30 ns). D12/D15 stand; keep-config unchanged (D5).
  No errata section in this document. No device ops.
