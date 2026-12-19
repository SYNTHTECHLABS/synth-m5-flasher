#!/usr/bin/env bash
# Writes one full image at 0x0 over the USB bridge. Usage: flash-usb.sh IMAGE.bin
# The device must already be in download mode (ESP32-S3 USB-Serial/JTAG, 303a:1001).
# This overwrites bootloader, partition table and apps. Make a backup first (see docs/TERMINAL.md).
set -eu
d="$(dirname "$(readlink -f "$0")")"
state="${SYNTH_M5_FLASHER_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/synth-m5-flasher}"
[ -f "${1:-}" ] || { echo "Usage: flash-usb.sh IMAGE.bin (file missing)" >&2; exit 1; }
[ -s "$state/bridge.pid" ] && kill "$(cat "$state/bridge.pid")" 2>/dev/null || true
sleep 1
bash "$d/bridge-start.sh"
sleep 8
python3 -m esptool --port socket://127.0.0.1:37870 --before no-reset --after no-reset --chip esp32s3 \
  write-flash --flash-mode keep --flash-size keep 0x0 "$1" 2>&1 | tail -20
