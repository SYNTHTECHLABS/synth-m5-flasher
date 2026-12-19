# Changelog

## [0.1.0] - 2026-12-19
Initial public release.
- Browser flasher (WebUSB, Web Serial where available) for ESP32-S3 M5Stack devices: read the 8 MiB flash in two halves with on-chip MD5 check, write a full image at 0x0 with on-chip MD5 verification.
- Write lock: refuses to write unless a verified backup for the selected device kind exists; double confirmation (last 4 MAC characters and the word `WRITE`); image sanity checks (ESP image header, ESP32-S3 chip id, partition table, size, device kind).
- Local loopback server with host check and strict CSP (`src/server.cjs`), `bin/m5flasher` start/stop/status.
- Terminal path for Termux: USB-to-TCP bridge (`terminal/usbbridge.py`) so `esptool` can talk to the device through `termux-usb`.
