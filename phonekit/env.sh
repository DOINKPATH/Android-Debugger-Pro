# shellcheck shell=bash
# phonekit env loader — sourced by laptop-side scripts.
# Loads a local, gitignored .env if present. Never commit real device IDs.
#
# Canonical variables:
#   ANDROID_SERIAL   ADB device serial (optional when only one device is attached)
#   BT_DEVICE_ADDR   Phone Bluetooth MAC (required only for Bluetooth reconnect)
#   PHONE_IP         Phone Wi-Fi / TCP ADB address (optional)
#   ADB_PORT         Wireless ADB port (default 5555)
#   ADB_PAIR_PORT    Android 11+ wireless pairing port (optional)
#   ADB_PAIR_CODE    Android 11+ wireless pairing code (optional, local only)
#   TERMUX_SSH_USER  Termux SSH username (default: termux)
#
# Legacy aliases still accepted: ADB_TARGET -> ANDROID_SERIAL, PHONE_BT_ADDR -> BT_DEVICE_ADDR

_phonekit_env_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "${PHONEKIT_SKIP_DOTENV:-0}" != 1 ] && [ -f "$_phonekit_env_root/.env" ]; then
  _phonekit_allexport=0
  case $- in *a*) _phonekit_allexport=1 ;; esac
  set -a
  # shellcheck disable=SC1091
  . "$_phonekit_env_root/.env"
  [ "$_phonekit_allexport" = 1 ] || set +a
  unset _phonekit_allexport
fi
unset _phonekit_env_root

if [ -z "${ANDROID_SERIAL:-}" ] && [ -n "${ADB_TARGET:-}" ]; then
  ANDROID_SERIAL="$ADB_TARGET"
fi
if [ -n "${ANDROID_SERIAL:-}" ]; then
  export ANDROID_SERIAL
fi

if [ -z "${BT_DEVICE_ADDR:-}" ] && [ -n "${PHONE_BT_ADDR:-}" ]; then
  BT_DEVICE_ADDR="$PHONE_BT_ADDR"
fi
BT_DEVICE_ADDR="${BT_DEVICE_ADDR:-}"
PHONE_IP="${PHONE_IP:-}"
ADB_PORT="${ADB_PORT:-5555}"
ADB_PAIR_PORT="${ADB_PAIR_PORT:-}"
ADB_PAIR_CODE="${ADB_PAIR_CODE:-}"
CAPTURE_DIR="${CAPTURE_DIR:-}"
TERMUX_SSH_USER="${TERMUX_SSH_USER:-termux}"
