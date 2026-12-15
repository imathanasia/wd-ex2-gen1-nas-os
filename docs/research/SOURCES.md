# SOURCES — `note-file: URL` index (append-only)

Collected from project notes/docs plus 2026-12-15 research.
Format: one `origin-file: URL` per line.

## Project-internal sources (mined)

NOTES.md: https://fox-exe.ru/WDMyCloud/WDMyCloud-Mirror/Developing/
NOTES.md: https://github.com/gisab/WDMC-Ex2
NOTES.md: https://support-en.wd.com/app/answers/detailweb/a_id/30295
NOTES.md: https://wd.hides.su/wd/Ex2/WDMC-Ex2/
NOTES.md: https://www.reddit.com/r/selfhosted/comments/1xz0wja/2013_wd_ex2_became_a_512_mb_arm_home_server_on/
NOTES.md: http://anionix.ddns.net/WDMyCloud/WDMyCloud-Gen2/
docs/IMAGE-CREDITS.md: https://github.com/gisab/WDMC-Ex2
docs/INSTALL-START-HERE.md: https://www.alexpage.de
docs/RESCUE.md: https://community.renesas.com/analog-products/f/interface/59125/upd720202---not-correctly-initializing-at-boot-but-firmware-update-working-and-manual-driver-binding-working-as-well/rss?ContentTypeId=0
docs/RESCUE.md: https://github.com/open-astro/uPD72020x
docs/RESCUE.md: https://lwn.net/Articles/815821/

## Kernel / driver sources (sub_chips.md, 2026-12-15)

sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/drivers/pci/controller/pci-mvebu.c
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/host/xhci-pci.c
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/host/xhci-pci-renesas.c
sub_chips.md: https://raw.githubusercontent.com/u-boot/u-boot/master/drivers/pci/pci_mvebu.c
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/v5.10/Documentation/devicetree/bindings/pci/mvebu-pci.txt
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/v5.10/Documentation/devicetree/bindings/pinctrl/marvell,armada-370-pinctrl.txt
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/arch/arm/boot/dts/marvell/armada-370-db.dts
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/arch/arm/boot/dts/marvell/armada-370-synology-ds213j.dts
sub_chips.md: https://raw.githubusercontent.com/torvalds/linux/master/drivers/mtd/nand/raw/marvell_nand.c
sub_chips.md: https://lists.infradead.org/pipermail/linux-mtd/2022-October/095227.html

## Board / MCU sources

sub_chips.md: https://raw.githubusercontent.com/openwrt/openwrt/master/target/linux/mvebu/files/arch/arm/boot/dts/marvell/armada-370-buffalo-ls421de.dts
sub_chips.md: https://github.com/openwrt/openwrt/pull/26584 (.patch) — WT69P3 serdev MFD driver
sub_chips.md: https://fox-exe.ru/WDMyCloud/Other/Weltrend_MCU/_help.txt
sub_chips.md: https://www.weltrend.com.tw/en/products/detail/GKTUIYUIY — WT6703F (Gen2) product page
sub_chips.md: https://www.marvell.com/support.html — support portal (hardware specifications archived locally, D20)

## Upstream PRs / mailing lists (sub_upstream.md, 2026-12-15)

sub_upstream.md: https://github.com/openwrt/openwrt/pull/19786 — mvebu upstream-DTS migration (merged 2025-09-26)
sub_upstream.md: https://github.com/openwrt/openwrt/pull/26584 — WD Cloud Mirror Gen1 support (open)
sub_upstream.md: https://github.com/openwrt/openwrt/pull/26000 — WT6703F EX2 Ultra driver (open)
sub_upstream.md: https://lore.kernel.org/linux-mtd/20220927024728.28447-1-chris.packham@alliedtelesis.co.nz — ce107713b722 keep-config logic fix (keywords in LINK_INDEX)
