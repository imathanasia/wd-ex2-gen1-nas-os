# Weltrend MCU on WD My Cloud EX2 Gen1

The board-management MCU is identified as **Weltrend WT69P3** on Gen1 / Mirror
Gen1 boards. Older notes in this project called it WT6703; that model belongs
to Gen2 / EX2 Ultra boards and should not be used for Gen1 command choices.

Sources:
- OpenWrt PR adding a `weltrend,wt69p3` serdev driver for Mirror Gen1:
  https://github.com/openwrt/openwrt/pull/26584
- Fox-exe MCU notes: `https://fox-exe.ru/WDMyCloud/Other/Weltrend_MCU/_help.txt`

## Transport

- `/dev/ttyS1` (UART1, mpp60/mpp61), 115200 8N1.
- Frames are 7 bytes: `FA <group> <cmd> <a1> <a2> <a3> FB`.
- ACK: `FA 30 00 00 00 00 FB`.
- The MCU **does reply** to several commands. The old claim that RX is not
  wired is wrong; earlier failures were likely baud/command mismatches.

## Verified and useful frames

| Action | Frame |
|---|---|
| Ready / OS load done | `FA 03 01 00 00 00 FB` |
| Shutdown | `FA 03 03 01 01 14 FB` |
| Reboot | `FA 03 03 02 01 0A FB` |
| Read temperature | `FA 03 08 00 00 00 FB` |
| Read RTC | `FA 01 08 01 01 00 FB` |
| MCU version | `FA 03 05 00 00 00 FB` |
| WoL enable/disable | `FA 03 0A 01/00 00 00 FB` |
| PHY power at poweroff | `FA 03 0C 01/00 00 00 FB` |
| Power LED | `FA 26 00 <mode<<4|color> 00 01 FB` |

LED colors: blue=1, yellow=2, red=4. Modes: off=0, on=1, blink=2, breath=4.
Example blue-on: `FA 26 00 11 00 01 FB`. The old `FA 03 06 ...` LED frames
are for a different generation and are likely wrong on Gen1.

Unsolicited events reported by the OpenWrt driver: `FA 20` RTC alarm,
`FA 21` power button, `FA 23` reset button.

## Fan

The Gen1 fan is driven by SoC GPIO (`gpio-fan`), not by MCU PWM commands.
Keep `wd-fan` on the thermal cooling device. Do not send MCU fan/PWM frames;
those belong to Gen2 firmware.

## Current implementation notes

- `rescue/wd-mcu` sends the ready, shutdown, WoL, RTC and temperature frames.
- `wd-mcu.service` runs at boot; the shutdown hook cuts power on poweroff.
- The power LED command should be migrated to `FA 26 ...` and verified visually.
- WoL should follow the configured NIC state; do not blindly enable it.
- A two-step shutdown (prepare + poweroff) is safer than a single frame.

## GPIO map

`6` fan max · `8` fan min · `16` fan power · `32` fan med · `13` USB power ·
`52/53/55/57` HDD LEDs · `54/56` HDD power · `64` reset button (active-low).
