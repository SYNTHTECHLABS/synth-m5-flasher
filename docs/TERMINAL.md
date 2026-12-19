# Terminal flashing on Termux

Android does not expose the ESP32-S3 USB-Serial/JTAG port as a serial device, so `esptool` cannot open it directly. `terminal/usbbridge.py` takes the file descriptor that `termux-usb` hands over, claims the CDC data interface with `libusb1`, and exposes it as a TCP socket on `127.0.0.1:37870`. `esptool` then uses `--port socket://127.0.0.1:37870`.

## Requirements

```bash
pkg install termux-api python libusb
pip install esptool libusb1
```

Install the *Termux:API* app. The device must be in **download mode** (`303a:1001`); `termux-usb -l` should list it and Android asks once for USB permission.

## Flash an image at 0x0

```bash
terminal/flash-usb.sh IMAGE.bin
```

The script (re)starts the bridge and runs
`esptool --before no-reset --after no-reset --chip esp32s3 write-flash --flash-mode keep --flash-size keep 0x0 IMAGE.bin`.
`esptool` verifies the written data. Over a plain socket there is no DTR/RTS reset line, so after flashing, unplug and replug the device to start the new firmware.

**Back up first.** Make an 8 MiB dump of the original firmware (see the main README) before writing anything; a full-image write overwrites bootloader, partition table and apps.

## Bridge details

- `usbbridge.py FD [PORT]`: data port `PORT` (default 37870), control port `PORT+1`. Sending the single byte `R` to the control port performs a software reset into the application via the CDC control lines (DTR/RTS).
- State files (`bridge.pid`, `bridge.log`) go to `$SYNTH_M5_FLASHER_STATE` (default `~/.local/state/synth-m5-flasher`).
- Only the first USB device reported by `termux-usb -l` is used. Attach just the target device.
- Both ports bind to loopback. Do not forward them.
