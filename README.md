# XIAO ESP32C6 Thread RCP flashing kit

English | [日本語](README.ja.md)

Prebuilt firmware and one-command flashing scripts that turn a Seeed Studio XIAO ESP32C6 into a Thread radio (RCP) for OpenThread Border Router (OTBR).

It includes official ESP-IDF fixes for USB-connected RCPs that stop responding. This kit is for you if your OTBR log shows the lines below and the radio stays dead until you replug it.

```text
[W] P-RadioSpinel-: radio tx timeout
[W] P-RadioSpinel-: RCP failure detected
```

## Quick start

You need Python 3, a USB cable that carries data, and an internet connection for the first run.

1. Download this repository and extract it (**Code** → **Download ZIP**).
2. Stop OTBR and any other program that uses the XIAO.
3. Flash it.

   Linux / macOS:

   ```bash
   bash flash.sh
   ```

   Windows: double-click `flash.bat`.

4. Read the warnings and type `yes`.
5. When you see "Flashing complete", start OTBR again.

The port is detected automatically. If there is more than one candidate, pass it yourself: `bash flash.sh /dev/ttyACM0` or `.\flash.bat COM5`.

Messages follow your system language: Japanese on a Japanese system, English otherwise. To choose, use `RCP_LANG=en bash flash.sh` or `.\flash.bat -Lang en`.

### OTBR settings

| Setting | Value |
| --- | --- |
| Connection | USB (such as `/dev/ttyACM0`) |
| Baud rate | 460800 |
| Flow control | None |
| Example radio URL | `spinel+hdlc+uart:///dev/ttyACM0?uart-baudrate=460800` |

After OTBR starts, `ot-ctl state` should print `leader`, `router` or `child`. Thread credentials are stored on the OTBR side, so I did not have to pair any device again after reflashing.

## Before you flash

- **This is for the XIAO ESP32C6 only.** The firmware drives GPIO3 and GPIO14 to select the onboard antenna. Do not flash it to other boards, even ones with an ESP32-C6. External antennas are not supported.
- Everything on the XIAO is erased.
- It has been tested in one home setup only. Long-term stability is not guaranteed.
- If flashing fails, unplug the board, hold the BOOT button while plugging it back in, and run the script again.

### Test results

| Item | Details |
| --- | --- |
| Date | 2026-12-26 to 2026-12-28 |
| OTBR | `ghcr.io/ownbee/hass-otbr-docker:v0.5.0` |
| Host | Ubuntu 26.04.1, Docker 29.9.2 |
| Matter devices | 10 |
| Before (ESP-IDF v5.5.4) | Stopped responding after 38 minutes, then again 12 seconds after a reset |
| After (this firmware) | 48 hours, with no hangs, no RCP recoveries and no OTBR restarts |

The firmware was flashed to a real board on Linux with the same esptool command that `flash.sh` runs. On Windows, only the steps up to launching esptool were tested, not flashing a real board. macOS is untested.

## What is fixed

| Fix | Source |
| --- | --- |
| A failed write no longer stalls all later transmissions | [espressif/esp-idf@851af55](https://github.com/espressif/esp-idf/commit/851af557f0be35648c7487aba02b107c62db5ddb) (already in v5.5.7) |
| A connected USB host is no longer reported as disconnected | [espressif/esp-idf@3c68628](https://github.com/espressif/esp-idf/commit/3c68628dcbdca3f0c5be863adf27df10e6f25d44) (two files taken from `release/v5.5`) |
| USB TX and RX buffers are 2,048 bytes | Based on [espressif/esp-idf@fb093e5](https://github.com/espressif/esp-idf/commit/fb093e5867370251c1285714abc537663ca48133) |

The base is ESP-IDF v5.5.7. Related issue: [espressif/esp-idf#18490](https://github.com/espressif/esp-idf/issues/18490)

As of 2026-12-26, no stable ESP-IDF release had all three. Once one does, build the official `examples/openthread/ot_rcp` instead of using this kit.

## Build it yourself

You need Docker. The first run downloads an ESP-IDF image of about 5 GB.

```bash
bash build/build.sh
```

The result is `build/out/xiao-esp32c6-ot-rcp.bin`. Its hash will differ from the prebuilt file because the build time is embedded.

## License

Everything created for this repository (the scripts, the READMEs and the changes in `build/src/`) is released under [CC0-1.0](LICENSE). Use, modify, sell or redistribute it freely, with no permission or credit needed. There is no warranty.

Parts that come from other projects keep their original licenses. If you redistribute the firmware, include the `licenses/` folder.

| Part | License |
| --- | --- |
| Scripts and READMEs | CC0-1.0 |
| `build/src/` | Based on Espressif's `ot_rcp` example. The C files are CC0-1.0; the other files, which carry no license header, come from ESP-IDF (Apache-2.0). USB, buffer and antenna settings were added |
| `build/patch/` | Apache-2.0 (Espressif Systems), unmodified |
| `firmware/*.bin` | Contains ESP-IDF (Apache-2.0), OpenThread (BSD-3-Clause), FreeRTOS (MIT, Copyright Amazon.com, Inc. or its affiliates), Mbed TLS (used under Apache-2.0) and newlib (BSD-style) |

This is a personal project. It is not affiliated with Espressif, Seeed Studio or the Thread Group.
