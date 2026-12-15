# sub_upstream — GitHub/kernel PR hunt (2026-12-15)

Single-writer evidence note. Links in `LINK_INDEX.md`/`SOURCES.md`.

## OpenWrt mvebu DTS migration + WD board support

- **PR #19786** "mvebu: use upstream DTS and add patches for the remaining
  diff" (stklcode) — **merged 2025-09-26**. Replaces in-tree DTS copies with
  kernel 6.12 upstream DTS + patches for 6 boards (Ctera C200-V2, ESPRESSObin
  Ultra, MOCHAbin, GL-MV1000, Methode eDPU/uDPU). **No WD boards involved.**
- **PR #26584** "mvebu: add support for WD Cloud Mirror" (lustmue) — **open**,
  REVIEW_REQUIRED (nicefile reviewing). Head `b16250ee6948` (verified
  2026-12-15): 3 commits, 13 files — `wt69p3` MCU packages, Mirror Gen1 DTS,
  board/image wiring. Adds WD My Cloud **Mirror Gen1** (Armada 370) — same
  hardware as EX2 Gen1 per the WD GPL archive — plus a `wt69p3` MCU driver
  package (command table audit in `sub_chips.md` §7). BKPepe (2026-12-03):
  legacy `armada_thermal` never registers DT zones, so the DTS `cpu-thermal`
  zone/fan map would stay unused. Effectively the OpenWrt counterpart to this
  project's prepared mainline DTS. **Q1 posted 2026-12-15 (D14); no reply yet**
  — last PR comment is ours (`2026-12-15T06:48:28Z`).
- **Mainline DTS status**: `arch/arm/boot/dts/marvell/Makefile` (master)
  lists 12 armada-370 boards; `armada-370-wd-my-cloud-ex2.dts` → **404**.
  This project's `dts/upstream/` patch would be the first mainline board
  file. EX2 Ultra (armada-385) likewise has no mainline DTS.

## linux-mtd / marvell_nand + `marvell,nand-keep-config`

- Commit **`ce107713b722`** (2022-09-27, O'Brien/Packham, reviewed Brezillon,
  signed Raynal) "mtd: rawnand: marvell: Use correct logic for
  nand-keep-config", Cc: stable, Fixes `7a08dbaedd36`. Verified in source:
  v5.10 `marvell_nand.c:2675` keeps timings *without* the property; master/
  6.12 `:2719` keeps them *with* it. **Exactly this project's root cause**
  (D5): 5.10 kept by default; 6.12 reprograms → +1-byte read shift, write
  abort.
- In-tree armada-370 users of the property (master grep): rn102/rn104 set
  it; Seagate NAS 2bay/4bay/personal-cloud and ds213j do **not**.
- Dec-2020 thread SHAs resolve to 2018 commits (f6997bec, b76401fc) — long
  merged; consistent with project notes (all 8 Raynal fixes in 6.12).
  Reproduction keywords in `LINK_INDEX.md`.
  No newer marvell-nand regressions found via GitHub commit search.

## xhci-pci / Renesas uPD720202 PERST#

- Commits **`bd3622e5b8e0`** (2026-02-20) "PCI/pwrctrl: generic: Add
  UPD720201/UPD720202 support" and **`4f95526e65fa`** (2026-03-24)
  dt-bindings — new mainline **PCI power-control (pwrctrl)** sequences
  PERST# for the Renesas chip. Recent; directly covers EX2 Gen1's uPD720202.
  Round-2 audit narrows this (D15): binding
  `bindings/usb/renesas,upd720201-pci.yaml` lists both `0014`/`0015` and
  requires three supplies, but `generic.c:123` matches only `0014`
  (uPD720201); all in-tree DTS users are qcom `0014` boards. EX2's
  uPD720202 (`0015`) cannot use pwrctrl today — bare node stays.
- Mainline mvebu convention (`armada-370-c200-v2.dts`, `8cd235b21605`):
  uPD720202 at `pcie@1,0` with `reset-gpios` on the **root-port node**
  (pci-mvebu drives PERST#), no pwrctrl child. `xhci-pci.c` (master): no
  PERST handling; no `xhci-pci-reset` module in mainline.

## Buffalo LS421DE

**No upstream presence.** Absent from the 12-board mainline list; no
OpenWrt PR/issue (search returned only unrelated fuzzy matches). Its DTS
still in-tree in OpenWrt (see `sub_chips.md` §1 for the pinmux lesson).

## Weltrend MCU drivers

- **PR #26000** "mvebu: add wt6703f support for wd cloud ex2 ultra"
  (lustmue, open) — WT6703F for EX2 Ultra (Armada 385): hwmon, LEDs,
  fan-control service.
- **PR #26584** adds sibling `wt69p3` (Mirror/EX2 Gen1, 115200 baud,
  RTC/wakealarm, multicolor power LED, WoL, power-off). Both share
  `0xFA…0xFB` framing; PR body plans one reconciled driver once merged.
  Local `docs/MCU.md` already corrects Gen1=WT69P3 (D13).

## Candidate developer questions

**Q1 → lustmue, OpenWrt PR #26584 — POSTED 2026-12-15 as repo owner (D14).**
EX2-vs-Mirror identity + NAND keep-config on 6.12. Text in WORKLOG.

**Q2 → Miquel Raynal, linux-mtd list — DRAFT (not posted; mailing list).**
Seagate Armada-370 boards missing keep-config since ce107713b722: audited,
or silently reprogramming? Would a DTS patch be welcome?

**Q3 → Gregory Clement / pwrctrl authors, kernel list — DRAFT (not posted).**
For a new mvebu board DTS with uPD720202: preferred pattern now —
root-port `reset-gpios` (pci-mvebu) or pwrctrl child node? Does pci-mvebu
reset-grant satisfy Renesas PERST# timing without pwrctrl?
Round-2 narrowing (D15): also ask whether `0015` (uPD720202) is expected
to join `0014` in `generic.c`, since the binding already documents it.

**Mainline DTS submission checklist (D18).** Two patches, in order:
(1) binding patch adding `wd,my-cloud-ex2` to the enum in
`Documentation/devicetree/bindings/arm/marvell/marvell,armada-370-xp.yaml`
(currently absent — verified 2026-12-15); (2) DTS patch
(`dts/upstream/armada-370-wd-my-cloud-ex2.dts`, 285 lines). No binding
work needed for `marvell,nand-keep-config` (already a `flag` type in
`marvell,nand-controller.yaml:83`). Re-run `make dtbs_check` over both
before sending. Hold until explicit approval for mailing-list submission.
