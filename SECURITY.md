# Security

- The server binds to `127.0.0.1` only, accepts `GET` only, checks the `Host` header, and sends a strict Content-Security-Policy. It has no upload or write endpoint; only the page, its scripts and a list of backup file names/sizes are served.
- All device access happens in the browser through WebUSB / Web Serial after you pick the device in the browser's own permission dialog.
- Writing replaces bootloader, partition table and apps. The page refuses to write without a backup for the selected device kind and asks for two typed confirmations. This protects against mistakes, not against someone with access to your browser session.
- The terminal bridge (`terminal/usbbridge.py`) listens on `127.0.0.1:37870` (control port `37871`) while a flash is running. Do not expose these ports.
- Images you flash may contain device keys or credentials (for example personalised images created by `synth-m5-hub`). Treat them like secrets and delete them after use.

Please report vulnerabilities through GitHub Security Advisories of this repository ("Report a vulnerability"). Do not post details in public issues.
