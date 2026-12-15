# LINK_INDEX — curated links (URL - what - why it matters)

Format: exact URL + one-line description + fact supported. Search
records included so a find can be reproduced later (PROCESS.md rules).

## Kernel drivers & bindings

- https://raw.githubusercontent.com/torvalds/linux/master/drivers/pci/controller/pci-mvebu.c - pci-mvebu source - `reset-gpios` is optional (`GPIOD_OUT_HIGH`, deassert + `reset-delay-us`, default 100 ms wait); absent GPIO → no-op. Supports D12.
- https://raw.githubusercontent.com/torvalds/linux/master/drivers/pci/pwrctrl/generic.c - PCI pwrctrl generic driver - matches `pci1912,0014` only (`:123`); **no `0015` entry** — the driver/binding asymmetry behind D15. No PERST# logic (regulators/clk/pwrseq only).
- https://raw.githubusercontent.com/torvalds/linux/master/Documentation/devicetree/bindings/usb/renesas,upd720201-pci.yaml - Renesas uPD720201/202 binding - enum `pci1912,0014` + `pci1912,0015`, requires `avdd33/vdd10/vdd33-supply`; no `reset-gpios`.
- https://raw.githubusercontent.com/torvalds/linux/master/Documentation/devicetree/bindings/arm/marvell/marvell,armada-370-xp.yaml - Armada 370/XP board binding - enum lacks `wd,my-cloud-ex2` (verified 2026-12-15); adding it is patch 1 of the D18 submission checklist.
- https://raw.githubusercontent.com/torvalds/linux/master/Documentation/devicetree/bindings/mtd/marvell,nand-controller.yaml - NAND controller binding - `marvell,nand-keep-config` already typed as `flag` (`:83`); no binding work needed for EX2 (D18).
- https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/host/xhci-pci.c - xhci-pci quirks - Renesas 0x0014=`XHCI_ZERO_64B_REGS`, 0x0015 (uPD720202)=+`XHCI_RESET_ON_RESUME`; plain xhci-pci defers to renesas driver when `CONFIG_USB_XHCI_PCI_RENESAS` set.
- https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/host/xhci-pci-renesas.c - renesas firmware loader - loads `renesas_usb_fw.mem`, 500×10µs≈500 ms retry, skips if ROM/U-Boot already ran FW. The builtin-trap source (SYNTHESIS §Boot).
- https://raw.githubusercontent.com/u-boot/u-boot/master/drivers/pci/pci_mvebu.c - U-Boot pci_mvebu - asserts PERST# via `reset-gpios` when defined; mirrors kernel behavior.
- https://raw.githubusercontent.com/torvalds/linux/v5.10/Documentation/devicetree/bindings/pci/mvebu-pci.txt - mvebu-pci DT binding - example `reset-gpios=<&gpio0 25 1>` on root port.
- https://raw.githubusercontent.com/torvalds/linux/master/drivers/mtd/nand/raw/marvell_nand.c - marvell_nand source - `NAND_KEEP_TIMINGS` iff DT `marvell,nand-keep-config` present (`:2721`); else ONFI-derived NDTR timings.
- https://lists.infradead.org/pipermail/linux-mtd/2022-October/095227.html - Oct-2022 linux-mtd patch thread - the inverted-logic fix (ce107713b722) for our exact root cause (D5).

## Board DTS & pinmux

- https://raw.githubusercontent.com/openwrt/openwrt/master/target/linux/mvebu/files/arch/arm/boot/dts/marvell/armada-370-buffalo-ls421de.dts - OpenWrt LS421DE DTS - ★ muxes `mpp56,mpp60,function="pcie"`; comment ties pins to uPD720202. Sibling-board proof for D12. **Do not copy pinmux to EX2** (pins are SATA-power/UART1 there).
- https://raw.githubusercontent.com/torvalds/linux/v5.10/Documentation/devicetree/bindings/pinctrl/marvell,armada-370-pinctrl.txt - Armada-370 pinmux table - MPP56=`clkreq0`, MPP60=`pcie(rstout)`+`sata0(prsnt)`+`uart1(rxd)`.
- https://raw.githubusercontent.com/torvalds/linux/master/arch/arm/boot/dts/marvell/armada-370-db.dts - Marvell DB reference board - both PCIe ports, `marvell,nand-keep-config` example.
- https://raw.githubusercontent.com/torvalds/linux/master/arch/arm/boot/dts/marvell/armada-370-synology-ds213j.dts - DS213j DTS - same pins used as GPIO on another 370 board (counter-example).

## MCU (WT69P3 Gen1 / WT6703F Gen2)

- https://github.com/openwrt/openwrt/pull/26584 (.patch) - ★ WT69P3 serdev MFD driver - FA/FB protocol, `WT69P3_CMD_LEN=7`, events FA20/21/23, hwmon temp, RTC, multicolor LED. Head `b16250ee6948` verified 2026-12-15; SYS table + 300 ms ACK audit in `sub_chips.md` §7 (D16). The upstreamable form of our `wd-mcu`.
- https://github.com/openwrt/openwrt/pull/26000 - WT6703F driver for EX2 Ultra (Armada 385) - sibling part; shared FA…FB framing, kept separate for now.
- https://fox-exe.ru/WDMyCloud/Other/Weltrend_MCU/_help.txt - raw MCU command/response examples from vendor GPL notes - temp `FA0308…`, WoL `FA030A…`, ready `FA0301…`, shutdown `FA0303010114FB`.
- https://www.weltrend.com.tw/en/products/detail/GKTUIYUIY - WT6703F product page - confirms WT6703 is the Gen2 part (why D6 was wrong).

## Upstream PRs & lists

- https://github.com/openwrt/openwrt/pull/19786 - mvebu upstream-DTS migration - merged 2025-09-26; no WD boards (6 others). Context for why PR #26584 matters.
- https://github.com/openwrt/openwrt/pull/26584 - WD Cloud Mirror Gen1 support (lustmue, open, REVIEW_REQUIRED) - same hardware as EX2 Gen1 per WD GPL archive; Q1 posted here 2026-12-15 (D14).
- https://lore.kernel.org/linux-mtd/20220927024728.28447-1-chris.packham@alliedtelesis.co.nz - ce107713b722 patch mail - patch mail. Reproduce via search: `"WD MyCloud Ex" Armada-370 pxa3xx-nand marvell-nfc site:lore.kernel.org/linux-mtd`.
- https://www.marvell.com/support.html - Marvell support portal - entry point. Hardware specifications archived locally (MV-S107978-00 Rev. G; D20); no errata sheet in that document.

## Community / vendor notes

- https://fox-exe.ru/WDMyCloud/WDMyCloud-Mirror/Developing/ - Mirror Gen1 dev notes (== EX2 Gen1 hardware) - U-Boot env, MCU, kernel trees. Source of GPIO map agreement with our DTS.
- https://github.com/gisab/WDMC-Ex2 - gisab's EX2 community repo - 5.10 kernel config baseline (`kernel.config-5.10.109-armada370` in `build/`).
- https://github.com/open-astro/uPD72020x - uPD72020x firmware tooling notes - Renesas FW `mem` handling reference.
- https://lwn.net/Articles/815821/ - LWN on xHCI/Renesas boot initialization - background for the resume-reset quirk.

## Search records (reproduction notes, 2026-12-15)

Technique that worked: bypass search engines, query GitHub raw/API directly
(`api.github.com/.../contents/arch/arm/boot/dts/marvell`, OpenWrt tree
listing) — found LS421DE, EX2-Ultra absence, WT69P3 PR.

- DuckDuckGo HTML (`html.duckduckgo.com/html/?q=`): initial hits for `Weltrend WT6703 datasheet protocol FA FB driver`, `Marvell Armada 370 88F6710 errata PCIe USB MPP pinmux reference`, `marvell,nand-keep-config 6.12 inverted default marvell_nand NAND timings`, `xhci-pci mvebu PERST reset-gpios pci-mvebu device tree`. Later challenged/rate-limited for EX2/WT6703/Hynix queries incl. `"H27U2G8F2CTR" datasheet timings`.
- Bing (PL locale): junk for all niche part queries. Bing RSS `&mkt=en-US&setlang=en-US&cc=us&format=rss`: only marketing hits.
- Brave Search: HTTP 429. Ecosia: 403. Mojeek: stub. Yandex: verification page. Startpage: stub.
- Direct blocks: `imrad.com.ua/...WT6703F.pdf` 403; datasheet4u Hynix 404; GitLab U-Boot page stuck "Loading" (used raw.githubusercontent instead).
- GitHub code search: REST `search/code` returned 401 in round 1, but authenticated `gh api search/code` worked in round 2 — e.g. `repo:torvalds/linux pci1912,0014` → 5 hits (driver, binding, 3 qcom DTS), `pci1912,0015` → 1 hit (binding only). That asymmetry is D15's core evidence.
- `raw.githubusercontent.com` intermittently 429 rate-limited in round 2; `cdn.jsdelivr.net/gh/torvalds/linux@master/...` worked as mirror for the same paths.

## Archived local copies — provenance (2026-12-15, D19-D20)

Copies are kept in gitignored `imports/` (binaries and vendor-licensed
files are not committed); hashes below are the verification record.

- **#1 Renesas blob — DONE (verified via corrected source).** Old links were dead ends: kernel.org `plain/renesas_usb_fw.mem` → 404 (blob is not in linux-firmware; WHENCE has no entry) and Debian has no `firmware-renesas` package ("No such package", pool 404). Correct source: AUR `upd72020x-fw` — https://aur.archlinux.org/packages/upd72020x-fw — tarball https://git.disroot.org/glektarssza/aur-upd72020x-fw/releases/download/v1.0.0-3/uPD72020x-Firmware-1.0.0.tar.gz (sha512 `9d7e61c9…261`, matches PKGBUILD). Inside: `UPDATE.mem` == `UPDATE.mem 2.0.2.6`, 13,012 B, `0x55aa`, sha256 `177560c224c73d040836b17082348036430ecf59e8a32d7736ce2b80b2634f97` → saved as `imports/renesas/renesas_usb_fw.mem`. Unblocks D17 (apply still needs kernel rebuild).
- **#3 Hynix datasheet — DONE.** `imports/hynix/H27U2G8F2CTR.PDF` (1,025,357 B, 63 pp, sha256 `05ed8a49…cea7d`). Table 28 timings extracted in `sub_chips.md` §9.
- **#4 lore patch mail — DONE.** `imports/lore/` HTML sha256 `3fac783c…8839`; diff identical to in-tree `ce107713b722`. Closed.
- **#2 Marvell 88F6710 — DONE (hardware specifications).** `imports/marvell/88F6710-Hardware-Specifications-MV-S107978-00-RevG.pdf` (1,350,775 B, 164 pp, sha256 `277bd89fad1e4fd12073acfea326925b60e5f91d44786d8b8b3e4038c906f09c`): "88F6710, 88F6707, and 88F6W11 Hardware Specifications", MV-S107978-00 Rev. G, 2014-04-03 Preliminary. Key confirmations in D20 / `sub_chips.md` §12. Entry point: https://www.marvell.com/support.html
