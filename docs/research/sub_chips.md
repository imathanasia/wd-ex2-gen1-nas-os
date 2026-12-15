# sub_chips — board chips, LKM, controllers (2026-12-15)

Single-writer evidence note. Synthesis in `SYNTHESIS.md`; links in
`LINK_INDEX.md`. Local EX2 DTS: `dts/armada-370-wd-my-cloud-ex2.dts`.

## 1. Renesas uPD720202 USB3 on PCIe — PERST# resolved as hardware pin

Local EX2 DTS enables `pcie@1,0/@2,0` with **no `reset-gpios`**; MPP56 =
SATA2-power GPIO, MPP60/61 = UART1→MCU, MPP13/GPIO0_13 = USB-power regulator
(always-on). OpenWrt's Buffalo LS421DE (same 88F6710 + uPD720202) instead
muxes `mpp56,mpp60,function="pcie"` on `&pciec` — per the upstream pinmux
table MPP56=`pcie(clkreq0)`, MPP60=`pcie(rstout)`. I.e. **PERST# is the SoC
hardware `rstout` pin, not a GPIO**, and LS421DE also has no `reset-gpios`.
EX2 frees neither pin, so its PERST must come from pci-mvebu's internal reset
(`PCIE_CTRL_MASTER_HOT_RESET`/`PCIE_DEBUG_SOFT_RESET`) and/or the always-on
USB-power rail (power-on reset of the Renesas part, already released by
stock U-Boot). **No EX2 PERST#/CLKREQ# GPIO mapping is public; copying
LS421DE pinmux would break EX2 UART1/SATA-power.** (D12)

Mainline `pci-mvebu.c` only optionally claims a `reset` GPIO
(`GPIOD_OUT_HIGH`, deassert + `reset-delay-us`, default `PCI_PM_D3COLD_WAIT`
= 100 ms, 100 µs refclk wait); absent GPIO → no-op. U-Boot `pci_mvebu.c`
mirrors this. `xhci-pci.c`: Renesas 0x0014=`XHCI_ZERO_64B_REGS`, 0x0015
(uPD720202)=+`XHCI_RESET_ON_RESUME`; with `CONFIG_USB_XHCI_PCI_RENESAS=y/m`,
plain `xhci-pci` defers (`-ENODEV`). `xhci-pci-renesas.c`: if firmware not
already running (ROM case → skip), loads `renesas_usb_fw.mem` via
`firmware_request_nowarn`, 500×10µs≈500 ms retry — no module-param for PERST
delay; delay knobs are DT `reset-delay-us` only.

## 2. Weltrend MCU — WT69P3 (Gen1), and it replies

Gen1/EX2/Mirror is **WT69P3, not WT6703** (WT6703 = Gen2/Ultra, different
command set). Transport `/dev/ttyS1` (MPP60/61), 115200 8N1, 7-byte frames
`FA <grp> <cmd> <a1> <a2> <a3> FB`, ACK `FA 30 00…FB` — **MCU does reply**
(fire-and-forget was wrong, D13). Upstreamable driver exists as OpenWrt
PR #26584 (out-of-tree MFD serdev: core + hwmon temp + RTC + multicolor LED,
`WT69P3_CMD_LEN=7`, events FA20/21/23); fox-exe notes give raw frames (temp
`FA0308…`, WoL `FA030A…`, ready `FA0301…`, shutdown `FA0303010114FB`). Gen1
fan is SoC `gpio-fan`, not MCU PWM. (D6 corrected by D13; `docs/MCU.md`
already updated.)

## 3. Armada 370 errata / MPP reference

Hardware specifications archived in §12 (D20); no errata sheet was
included in that document. Reference: `marvell,armada-370-pinctrl.txt` (mpp14/15=`clkreq0/1`,
mpp56=`clkreq0`, mpp60=`pcie(rstout)`+`sata0(prsnt)`+`uart1(rxd)`),
`armada-370-db.dts` (both PCIe ports). `ARCH_MVEBU` selects `PCI_QUIRKS`
generically; no 370-specific PCIe/USB quirk in mainline.

## 4. Hynix H27U2G8F2CTR-BCTR NAND

256 MiB SLC, 2048 B page / 64 B OOB / 128 KiB erase (local docs). Timing
table retrieved in §9. Mechanism confirmed in source: `marvell_nand.c:2721` sets
`NAND_KEEP_TIMINGS` iff DT `marvell,nand-keep-config` present; otherwise
`setup_data_interface()` derives NDTR0/1 from ONFI SDR timings. Linux-mtd
Oct-2022 patch: logic inverted in 6.12 by `7a08dbaedd36`, fixed by
`ce107713b722` so keep-config ⇒ keep U-Boot timings. **Local bug:** EX2 DTS
in `dts/` lacks the property; `dts/upstream/` variants add it — diff is
exactly that one line. (D5)

## 5. LKM vs builtin (no-initramfs, root on USB)

All `tristate` in Kconfig, but boot-critical ⇒ `=y`: `PCI_MVEBU` (depends
`ARCH_MVEBU&&PCI`), `USB_XHCI_PCI`+`USB_XHCI_PCI_RENESAS`,
`USB_STORAGE`/`USB_UAS` (depends `SCSI`), `MTD_RAW_NAND`/`MTD_NAND_MARVELL`
if NAND root/kernel. Modules load only after rootfs mounts. **Trap:**
builtin Renesas probes before rootfs ⇒ `renesas_usb_fw.mem` must be embedded
(`CONFIG_EXTRA_FIRMWARE`) *unless* U-Boot/ROM already ran FW (common case —
driver short-circuits). As `=m`, firmware loads normally from
`/lib/firmware` post-mount.

## Search records

See `LINK_INDEX.md` §Search records (DuckDuckGo HTML worked then
bot-challenged; GitHub raw/API bypass succeeded).

## Round-2 addendum (2026-12-15) — pwrctrl, WT69P3 driver, FW embedding

### 6. PCI pwrctrl for uPD720201/202 — driver/binding asymmetry (D15)

Binding `Documentation/devicetree/bindings/usb/renesas,upd720201-pci.yaml`
(title "UPD720201/UPD720202 USB 3.0 xHCI Host Controller (PCIe)") documents
both compatibles — `pci1912,0014` (uPD720201) and `pci1912,0015`
(uPD720202) — and **requires** `avdd33-supply`, `vdd10-supply`,
`vdd33-supply`; it defines no `reset-gpios`. The pwrctrl driver
(`drivers/pci/pwrctrl/generic.c:121-124`) matches **only**
`pci1912,0014`. Code search (`repo:torvalds/linux pci1912,0014`) returns
5 hits: the driver, the binding, and three qcom DTS files
(`qcs6490-rb3gen2`, `sm8650-ayaneo-pocket-s2`, `qcs8550-ayaneo-pocket-ds`)
— all `0014` parts modeled with real switched regulators (e.g.
`sm8650-ayaneo-pocket-s2.dts:1297-1305`). The pwrctrl driver itself
contains no PERST# sequencing (regulators/clk/pwrseq only); PERST# timing
belongs to host-bridge glue. **Verdict for EX2:** uPD720202 is `0015`,
which the driver does not match, and EX2 has no switched slot supplies —
a pwrctrl child node would not probe. Bare `pcie@1,0` (current
`dts/upstream/` shape) remains correct today. Revisit if upstream adds
`0015` to `generic.c`.

### 7. WT69P3 upstream driver pattern (D16)

OpenWrt PR #26584 head `b16250ee694858eba4c785f9fa1d5fb8cffb2cbe`
(3 commits, 13 files) packages the MCU as out-of-tree OpenWrt kernel
packages under `package/kernel/wt69p3/src/` (serdev MFD core, hwmon,
RTC, multicolor LED) plus a generic `999-mfd-core-kconfig-prompt.patch`.
Verified constants (`wt69p3.h`): frame `0xFA…0xFB`, `CMD_LEN=7`,
`CMD_ACK=0x30`, RTC reply 13 bytes; groups RTC `0x01`, SYS `0x03`;
SYS commands READY `0x01`, APR `0x02`, POWER `0x03`, MCU_VER `0x05`,
TEMP `0x08`, WOL `0x0a`, PHY-standby `0x0c`; unsolicited events
RTC-alarm `0x20`, power-button `0x21`, reset-button `0x23`; waits use
`msecs_to_jiffies(300)` with ACK check. Power-off/reboot go through
`register_sys_off_handler` (POWER_OFF_PREPARE/POWER_OFF/RESTART_PREPARE);
PHY standby reads cached ethtool WoL state via netdevice notifier.
BKPepe's PR note (2026-12-03): the legacy `armada_thermal` path never
registers DT thermal zones, so a `cpu-thermal` zone (and any fan trip
mapping on it) in the Mirror/EX2 DTS stays unused — EX2 fan control must
not depend on that zone. Local `wd-mcu` predates this and stays until a
revisit; commands above are the adoption reference.

### 8. Renesas firmware embedding recipe (D17, not applied)

Current kernel config (`build/config-6.12.117`): `CONFIG_PCI_MVEBU=y`,
`CONFIG_USB_XHCI_PCI=y`, `CONFIG_USB_XHCI_PCI_RENESAS=y`,
`CONFIG_USB_STORAGE=y`, `# CONFIG_USB_UAS is not set`,
`CONFIG_EXTRA_FIRMWARE=""`. Driver `xhci-pci-renesas.c`:
`RENESAS_FW_NAME="renesas_usb_fw.mem"`, `MODULE_FIRMWARE(...)`; blob must
be 4–64 KiB with little-endian `0x55aa` header (size/version sanity
checks in source); `firmware_request_nowarn` load with ROM fallback, and
an early-out when firmware is already running (the usual ROM/U-Boot
case). Recipe when the blob is in hand: place `renesas_usb_fw.mem` in
the kernel `firmware/` dir (or `CONFIG_EXTRA_FIRMWARE_DIR`), set
`CONFIG_EXTRA_FIRMWARE="renesas_usb_fw.mem"`, rebuild — builtin driver
then finds the blob pre-rootfs. Blob source verified in §10. Also
note `CONFIG_USB_UAS` unset: USBAttachedSCSI disks will not use the UAS
fast path; storage-class sticks still work via `USB_STORAGE`.

## Round-3 addendum (2026-12-15) — archived copies received (D19)

Archived copies: Hynix datasheet PDF and the lore.kernel.org patch page.
Files now live in
gitignored `imports/` (`hynix/`, `lore/`, `renesas/`) — hashes below are
the verification record; binaries themselves are not committed.

### 9. Hynix H27U2G8F2CTR timing table — retrieved (supersedes §4 weak negative)

File: `imports/hynix/H27U2G8F2CTR.PDF`, 1,025,357 bytes, 63 pages,
sha256 `05ed8a49511fa655171c1adfe3046411ac9d88787f91256c84cd25763b2cea7d`
(alldatasheet mirror of Hynix `H27(U_S)2G8_6F2C`, Rev 0.0 Apr 2010;
ordering table lists `H27U2G8F2C` x8, 2.7–3.6 V, TSOP — EX2's
`H27U2G8F2CTR-BCTR` is this family). Organization: 2048 blocks × 64 pages ×
(2048+64) B; ONFI 1.0 command set; parameter page reports timing modes
0–5 supported. **Table 28 AC timings, 3.0 V column** (min/max as
relevant): tCLS 12, tCLH 5, tCS 20, tCH 5, tWP 12, tALS 12, tALH 5,
tDS 12, tDH 5, tWC 25, tWH 10, tADL 70, tR 25 µs, tAR 10, tCLR 10,
tRR 20, tRP 12, tWB 100, **tRC 25**, **tREA 20**, tCR 10, tRHZ 100,
tCHZ 30, tCSD 10, tRHOH 15, tRLOH 5, tCOH 15, tREH 10, tIR 0,
tRHW 100, tWHR 60 (ns unless noted). tRC=tWC=25 ns is exactly ONFI SDR
mode 5 — i.e. what `setup_data_interface()` would program from ONFI
timings when `nand-keep-config` is absent (the D5 failure path); with
keep-config the driver keeps U-Boot's timings instead. The "close the
timing question without keep-config" goal is therefore answerable from
this table, but keep-config remains the correct EX2 setting (D5).

### 10. Renesas blob — correct source found (supersedes §8 fetch note)

The blob is **not** in the linux-firmware repo (WHENCE grep: no
`renesas_usb_fw.mem` entry; kernel.org `plain/…` → 404) and Debian has
no `firmware-renesas` package (packages.debian.org: "No such package").
Canonical obtainable source is the Renesas uPD72020x firmware package as
packaged by AUR `upd72020x-fw`: tarball
`uPD72020x-Firmware-1.0.0.tar.gz` from
`https://git.disroot.org/glektarssza/aur-upd72020x-fw/releases/download/v1.0.0-3/`
(PKGBUILD sha512 `9d7e61c99a0f46d0ae96505317e763a468d3e8006f7398d10899ab78532b1ace608662b8a1b410a5577b268dc1f9275d1ebe3d03d209b85b2c4307ceb48dd261`
— downloaded copy matches). Inside, the variants are `UPDATE.mem`
2.0.1.3 / 2.0.2.0 / 2.0.2.6; plain `UPDATE.mem` is byte-identical to
2.0.2.6 (sha256 `177560c224c73d040836b17082348036430ecf59e8a32d7736ce2b80b2634f97`,
13,012 bytes, LE16 `0x55aa`) — the uPD720202 variant EX2 needs, and the
file AUR installs as `/usr/lib/firmware/renesas_usb_fw.mem`. Saved
locally at `imports/renesas/renesas_usb_fw.mem` (+ provenance tarball)
— **gitignored, not committed** (custom Renesas license). D17 embedding
recipe (§8) now has its input; applying it still requires a kernel
rebuild decision.

### 11. Lore patch mail — received, matches in-tree commit

Archived lore page (sha256 `3fac783cc525d4afce11f9db045bb5db3e52b150a2510958357969f4c88db439`,
`imports/lore/`): Chris Packham 2022-09-27, the one-line inversion in
`marvell_nand_chip_init` (`2455a58..b248c5f`) — identical to in-tree
`ce107713b722`. Author notes worth keeping: bug "lurking for 4 years",
noticed because their bootloader used maxed-out NAND timings. No
difference from the merged commit; nothing further to chase here.

### 12. Marvell 88F6710 hardware specifications — PERST#/CLKREQ#/NAND (D20)

File: `imports/marvell/88F6710-Hardware-Specifications-MV-S107978-00-RevG.pdf`,
1,350,775 bytes, 164 pages, sha256
`277bd89fad1e4fd12073acfea326925b60e5f91d44786d8b8b3e4038c906f09c`
("88F6710, 88F6707, and 88F6W11 Hardware Specifications", Doc.
MV-S107978-00 Rev. G, April 3, 2014, Preliminary; proprietary,
gitignored — not committed). This is the hardware specification, not an
errata sheet (no errata section found in the extracted text).

- **PCIe reset out (PERST# equivalent):** Tables 17-18 (PCIe0/PCIe1 pin
  descriptions) list `PCIe_RST_OUTn` as an output pin implemented on the
  MPP interface, "Endpoint external triggered reset". §6.1 (MPP
  functionality) lists `PCIe_RST_OUTn`: "PCIe reset out indication".
  §7.3 "PCI Express Reset": as Root Complex the device generates Hot
  Reset when software sets the PCIe Control register's
  `<conf_mstr_hot_reset>` bit; on hot reset or link failure an internal
  reset indication is generated (maskable via ConfMskHotReset /
  ConfMskLinkFail) and "can be routed to the PCIe_RST_OUTn signal
  (multiplexed on MPP[60]) to reset components on the board without
  resetting the entire device (e.g. reset only the endpoint card)".
  Only the PCIe0 port can generate the internal reset indication.
  This confirms D12/D15 from the primary source: the reset-out is a
  hardware MPP[60] signal driven by the `conf_mstr_hot_reset`
  mechanism pci-mvebu uses — not a free GPIO. EX2 uses MPP60 for
  UART1→MCU, so EX2 cannot route it; the internal hot-reset path stands.
- **Clock request:** `PCIe_CLKREQ0` / `PCIe_CLKREQ1` are MPP inputs:
  endpoints may drive the request high to gate the reference clock;
  in normal operation the clock out is driven low (not held). If the
  CLKREQ pins are not required, the MPPs must be configured to a
  different mode (§3 unused-interface strapping note; §6.1). Same
  constraint as §1: EX2 MPP56 is already assigned (SATA2-power), so
  no EX2 clkreq routing exists to add.
- **NAND AC timings (SoC side, Table 74, §9.6.13, p.129):** tWC 30 ns,
  tWP 10 ns, tWH 15 ns, tRC 30 ns, tRP 10 ns, tREH 15 ns, skew factors
  ±3 ns (CL = 10 pF; measured VIL(max)→VIH(min)). These are the SoC
  controller interface minima and are distinct from the Hynix chip-side
  Table 28 values in §9 (tRC/tWC 25 ns = ONFI mode 5). No change to
  D5: `marvell,nand-keep-config` (keep U-Boot timings) remains the
  correct EX2 setting.
