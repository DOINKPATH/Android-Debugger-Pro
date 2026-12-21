# shellcheck shell=bash
# Shared laptop/Termux helpers for phonekit. Source after env.sh.

phonekit_in_termux() {
  [ -n "${TERMUX_VERSION:-}" ] && return 0
  [ -d /data/data/com.termux/files/usr ] && return 0
  return 1
}

phonekit_device_listed() {
  local serial="$1"
  adb devices 2>/dev/null | awk -v serial="$serial" '
    NR > 1 && $1 == serial && $2 == "device" { found = 1 }
    END { exit !found }
  '
}

phonekit_selected_serial() {
  local endpoint=""
  if [ -n "${ANDROID_SERIAL:-}" ] && phonekit_device_listed "$ANDROID_SERIAL"; then
    printf '%s\n' "$ANDROID_SERIAL"
    return 0
  fi
  if [ -n "${PHONE_IP:-}" ]; then
    endpoint="${PHONE_IP}:${ADB_PORT:-5555}"
    if phonekit_device_listed "$endpoint"; then
      printf '%s\n' "$endpoint"
      return 0
    fi
  fi
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    return 0
  fi
  adb devices 2>/dev/null | awk '
    NR > 1 && $2 == "device" { print $1; exit }
  '
}

phonekit_adb() {
  local serial
  serial="$(phonekit_selected_serial)"
  if [ -n "$serial" ]; then
    command adb -s "$serial" "$@"
  else
    command adb "$@"
  fi
}

phonekit_dev_up() {
  local serial
  serial="$(phonekit_selected_serial)"
  [ -n "$serial" ]
}

phonekit_require_device() {
  local hint="${1:-run ./adbw first}"
  if phonekit_dev_up; then
    return 0
  fi
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    echo "Configured ADB device is not attached. ${hint}" >&2
  else
    echo "No ADB device attached. ${hint}" >&2
  fi
  return 1
}

phonekit_local_ipv4s() {
  ip -o -4 addr show 2>/dev/null | awk '{ print $4 }' | cut -d/ -f1
}

phonekit_lan_candidates() {
  local self host
  self="$(phonekit_local_ipv4s | tr '\n' ' ')"
  ip -o -4 neigh show 2>/dev/null | awk '
    $NF == "REACHABLE" || $NF == "DELAY" || $NF == "STALE" || $NF == "PROBE" { print $1 }
  ' | while read -r host; do
    [ -n "$host" ] || continue
    case " $self " in
      *" $host "*) continue ;;
    esac
    printf '%s\n' "$host"
  done
}

phonekit_bt_peer_ip() {
  local self peer
  self="$(ip -o -4 addr show bnep0 2>/dev/null | awk '{ print $4 }' | cut -d/ -f1)"
  peer="$(ip -o -4 neigh show dev bnep0 2>/dev/null | awk '
    $NF == "REACHABLE" || $NF == "DELAY" || $NF == "STALE" || $NF == "PROBE" { print $1; exit }
  ')"
  if [ -n "$peer" ] && [ "$peer" != "$self" ]; then
    printf '%s\n' "$peer"
    return 0
  fi
  return 1
}

phonekit_redact() {
  # Strip ADB serials, Bluetooth MACs, and wireless endpoints from text.
  local serial_re=""
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    serial_re="$(printf '%s' "$ANDROID_SERIAL" | sed 's/[][\\.^$*]/\\&/g')"
  fi
  if [ -n "$serial_re" ]; then
    sed -e "s/${serial_re}/[serial]/g"
  else
    cat
  fi | sed -E \
    -e 's/([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}/[bt-addr]/g' \
    -e 's/\b[0-9]{1,3}(\.[0-9]{1,3}){3}:[0-9]{2,5}\b/[adb-endpoint]/g' \
    -e 's/\b[A-Za-z0-9._:-]{6,64}\b/[id]/g'
}

phonekit_capture_dir() {
  local root dir
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  dir="${CAPTURE_DIR:-$root/captures}"
  mkdir -p "$dir"
  chmod 700 "$dir"
  printf '%s\n' "$dir"
}

phonekit_ssh_user() {
  printf '%s\n' "${TERMUX_SSH_USER:-${1:-termux}}"
}
