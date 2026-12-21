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
export PHONEKIT_FAKE_ADB_FORWARD_FILE="$FAKEBIN/forward"
export PHONEKIT_SKIP_DOTENV=1
unset BT_DEVICE_ADDR PHONE_BT_ADDR PHONE_IP ADB_PAIR_CODE || true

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

assert_output() {
  local name="$1" needle="$2"
  shift 2
  local out
  if out="$("$@" 2>&1)" && printf '%s\n' "$out" | grep -q "$needle"; then
    echo "PASS $name"
    pass=$((pass + 1))
  else
    echo "FAIL $name"
    fail=$((fail + 1))
  fi
}

assert_output "dbg help" "usage: dbg" "$ROOT/phonekit/dbg" --help
assert "flash-safe refuses" bash -c "! '$ROOT/phonekit/flash-safe'"
assert "adbw sees configured device" "$ROOT/phonekit/adbw"
assert_output "status runs" "adb state: device" "$ROOT/phonekit/status"
assert_output "dbg logcat" "fake-log line" "$ROOT/phonekit/dbg" logcat --lines 5
assert "adbr detach" "$ROOT/phonekit/adbr" --detach
assert "adbr detach installs mapping" grep -q "tcp:5022 tcp:8022" "$PHONEKIT_FAKE_ADB_FORWARD_FILE"
assert "srvwatch once succeeds when device is up" "$ROOT/phonekit/srvwatch" --once

ANDROID_SERIAL="OTHERSERIAL99"
export ANDROID_SERIAL
PHONEKIT_FAKE_ADB_STATE=device
export PHONEKIT_FAKE_ADB_STATE
assert "adbw fails when configured serial differs" bash -c "! '$ROOT/phonekit/adbw'"
ANDROID_SERIAL="TESTSERIAL01"
export ANDROID_SERIAL

PHONEKIT_FAKE_ADB_STATE=none
export PHONEKIT_FAKE_ADB_STATE
assert "srvwatch once fails when device is down" bash -c "! '$ROOT/phonekit/srvwatch' --once"
assert "ssh2termux fails without device" bash -c "! '$ROOT/phonekit/ssh2termux'"
assert "adbw fails without device or PHONE_IP" bash -c "! '$ROOT/phonekit/adbw'"

echo
echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
