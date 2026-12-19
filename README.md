<p align="left"><a href="https://synthtechlabs.github.io/"><img src="docs/logo.png" width="84" alt="SYNTH Tech Labs"></a></p>

# SYNTH.M5 FLASHER

**Project page:** [synthtechlabs.github.io/projects/m5-flasher](https://synthtechlabs.github.io/projects/m5-flasher/) · **All SYNTH.UNIVERSE tools:** [synthtechlabs.github.io](https://synthtechlabs.github.io/) · **Help:** [support](https://synthtechlabs.github.io/support/)

A small local web page that reads, backs up and writes the flash of **ESP32-S3 M5Stack devices** (StickS3, AtomS3R-CAM, AtomS3R with display) straight from a phone or PC browser over USB. It also includes a Termux bridge so `esptool` can flash through `termux-usb`.

Part of [SYNTH.UNIVERSE](https://github.com/SYNTHTECHLABS/synth-control). Companion tool: [synth-m5-hub](https://github.com/SYNTHTECHLABS/synth-m5-hub) (creates personalised images, talks to the devices over Wi-Fi).

- Runs entirely locally: a Node server on `127.0.0.1:37860` hands out the page; nothing is uploaded anywhere.
- No dependencies to install (esptool-js and the WebUSB polyfill are bundled, see `THIRD_PARTY_NOTICES.md`).
- Reading checks every 4 MiB half with the chip's own MD5 before saving it.
- Writing is locked until a backup for that device kind exists, and needs two typed confirmations.

## Requirements

- Node.js 18+.
- A Chromium-based browser with WebUSB (Chrome on Android works). Web Serial is not available on Android; use the **WebUSB** button there.
- A USB-C **data** cable. The device must be in download mode (hold the reset button until the green LED lights, then release).

## Quick start

```bash
git clone https://github.com/SYNTHTECHLABS/synth-m5-flasher
cd synth-m5-flasher
bin/m5flasher start        # http://127.0.0.1:37860/
```

Open the page in the browser, press **Connect (WebUSB)** and choose the *USB JTAG/serial* device (`303a:1001`).

| Command | Effect |
|---|---|
| `bin/m5flasher start` | start the page server in the background |
| `bin/m5flasher stop` | stop it |
| `bin/m5flasher status` | `running` / `stopped` |

Environment: `SYNTH_M5_FLASHER_PORT` (default `37860`), `SYNTH_M5_BACKUPS` (folder with verified backups, default `~/.synth-m5/backups`), `SYNTH_M5_FLASHER_STATE` (pid/log folder).

## Workflow

1. **Read** the original firmware of the device: part A (`0x0`, 4 MiB) and part B (`0x400000`, 4 MiB). The browser saves `CAM-A.bin` / `CAM-B.bin` (or `DISPLAY-…`, `M5-…`) to your downloads folder. Each part is compared with the chip's MD5 first; a mismatch saves nothing. If the connection drops, progress is kept; replug, re-enter download mode, reconnect without reloading the page, and continue.
2. **Verify the backup** so the write lock opens. The page looks for verified backups at `/backups` (the folder above, files named `AtomS3R-CAM-*.bin`, `AtomS3R-Display-*.bin`, `StickS3-*.bin`). [synth-m5-hub](https://github.com/SYNTHTECHLABS/synth-m5-hub) creates them with `m5hub cambackup`, `m5hub displaybackup` and `m5hub backup`; you can also place a full 8 MiB dump there yourself.
3. **Write** a full image at `0x0` (a personalised image from the hub, or an 8 MiB backup to restore). The page checks the file (ESP image header, ESP32-S3 chip id, partition table at `0x8000`, size, device kind), shows its SHA-256, and requires the last four characters of the device MAC plus the word `WRITE`. After writing, the chip's MD5 of the written range is compared.
4. Power-cycle the device (unplug and replug without holding reset).

Writing replaces bootloader, partition table and all apps. A device that stays in download mode can always be written again; keep the 8 MiB backup to restore the stock firmware.

## Terminal path (Termux)

If the browser route is not an option, `terminal/flash-usb.sh IMAGE.bin` writes an image at `0x0` through a USB-to-TCP bridge. See [docs/TERMINAL.md](docs/TERMINAL.md).

## Status

- Reading over Chrome WebUSB and the terminal write path (`termux-usb` + `esptool`, hash-verified) have been used on an AtomS3R-CAM from an Android phone. On that phone, long reads were sometimes interrupted, most likely by browser memory pressure: close other tabs and keep the screen on. Progress made so far is kept while the page stays open.
- The browser **write** path follows the same esptool-js calls but has not been confirmed on hardware yet. Other models (StickS3, AtomS3R display) are accepted by the checks but not verified on hardware.

## SYNTH.CONTROL

Service entry for the Control Center: id `synth-m5-flasher`, port `37860`, start `bin/m5flasher start`, stop `bin/m5flasher stop`.

<!-- credits -->
## Credits

SYNTH.M5 FLASHER builds on the work of these projects. Thank you!

- [Termux](https://termux.dev/) — Termux contributors
- [Node.js](https://nodejs.org/) — OpenJS Foundation
- [esptool and esptool-js](https://github.com/espressif/esptool-js) — Espressif Systems
- [web-serial-polyfill](https://github.com/google/web-serial-polyfill) — Google LLC

All credits: [synthtechlabs.github.io/credits/](https://synthtechlabs.github.io/credits/). Names and logos belong to their owners; this project is independent and not affiliated with them.
<!-- /credits -->

## License

Apache-2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE).
