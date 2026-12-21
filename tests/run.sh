#!/usr/bin/env bash
# Offline phonekit tests. Uses tests/fakes/adb; no phone required.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAKEBIN="$(mktemp -d)"
trap 'rm -rf "$FAKEBIN"' EXIT
cp "$ROOT/tests/fakes/adb" "$FAKEBIN/adb"
chmod +x "$FAKEBIN/adb"
export PATH="$FAKEBIN:$PATH"
export HOME="$FAKEBIN/home"
mkdir -p "$HOME"
export ANDROID_SERIAL="TESTSERIAL01"
unset BT_DEVICE_ADDR PHONE_IP ADB_PAIR_CODE || true

pass=0
fail=0
assert() {
  local name="$1"
  shift
  if "$@"; then
    echo "PASS $name"
    pass=$((pass + 1))
  else
    echo "FAIL $name"
    fail=$((fail + 1))
  fi
}

assert "dbg help" "$ROOT/phonekit/dbg" --help
assert "flash-safe refuses" bash -c "! '$ROOT/phonekit/flash-safe'"
assert "adbw sees configured device" "$ROOT/phonekit/adbw"
assert "status runs" "$ROOT/phonekit/status"
assert "dbg logcat" "$ROOT/phonekit/dbg" logcat --lines 5
assert "adbr detach" "$ROOT/phonekit/adbr" --detach
assert "srvwatch once succeeds when device is up" "$ROOT/phonekit/srvwatch" --once

PHONEKIT_FAKE_ADB_STATE=none
export PHONEKIT_FAKE_ADB_STATE
assert "srvwatch once fails when device is down" bash -c "! '$ROOT/phonekit/srvwatch' --once"
assert "ssh2termux fails without device" bash -c "! '$ROOT/phonekit/ssh2termux'"
assert "adbw fails without device or PHONE_IP" bash -c "! '$ROOT/phonekit/adbw'"

echo
echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
