# Android-Debugger-Pro

Laptop-side Android debugging and phone control plane for a Kali host and a Termux phone.

The working tools live in [`phonekit/`](phonekit/README.md). Start there.

## Quick start

```bash
cp .env.example .env
# set ANDROID_SERIAL / PHONE_IP / BT_DEVICE_ADDR in .env
cd phonekit
./adbw
./status
./dbg logcat --lines 100
./ssh2termux
```

Device serials, Bluetooth addresses, pairing codes, and captures stay local. Do not commit `.env` or `captures/`.

## What this repo is

- Connect: USB, wireless debugging, optional Bluetooth
- Debug: logcat, bugreport, dumpsys, screenshot, screenrecord, package inspect
- Bridge: ADB reverse tunnel into Termux SSH
- Guardrails: Magisk/root/flash actions stay read-only or refused until unlock

See [`phonekit/playbook.md`](phonekit/playbook.md) for the full procedure.
