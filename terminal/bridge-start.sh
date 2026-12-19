#!/usr/bin/env bash
# Starts the USB<->TCP bridge (port 37870) for the first attached USB device (Termux).
set -eu
d="$(dirname "$(readlink -f "$0")")"
state="${SYNTH_M5_FLASHER_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/synth-m5-flasher}"
mkdir -p "$state"
dev="$(termux-usb -l | tr -d '[]" \n,')"
[ -n "$dev" ] || { echo "No USB device found (termux-usb -l is empty)." >&2; exit 1; }
nohup termux-usb -r -e "python3 $d/usbbridge.py" "$dev" > "$state/bridge.log" 2>&1 &
echo $! > "$state/bridge.pid"
