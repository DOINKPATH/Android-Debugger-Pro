# shellcheck shell=bash
# Shared laptop/Termux helpers for phonekit. Source after env.sh.

phonekit_in_termux() {
  [ -n "${TERMUX_VERSION:-}" ] && return 0
  [ -d /data/data/com.termux/files/usr ] && return 0
  return 1
}

phonekit_adb() {
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    command adb -s "$ANDROID_SERIAL" "$@"
  else
    command adb "$@"
  fi
}

phonekit_dev_up() {
  if [ -n "${ANDROID_SERIAL:-}" ]; then
    adb devices 2>/dev/null | awk -v serial="$ANDROID_SERIAL" '
      NR > 1 && $1 == serial && $2 == "device" { found = 1 }
      END { exit !found }
    '
  else
    adb devices 2>/dev/null | awk '
      NR > 1 && $2 == "device" { found = 1 }
      END { exit !found }
    '
  fi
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

phonekit_redact() {
  # Strip ADB serials, Bluetooth MACs, and wireless endpoints from text.
  sed -E \
    -e 's/([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}/[bt-addr]/g' \
    -e 's/\b[0-9]{1,3}(\.[0-9]{1,3}){3}:[0-9]{2,5}\b/[adb-endpoint]/g' \
    -e 's/\b[A-Z0-9]{8,20}\b/[id]/g'
}

phonekit_capture_dir() {
  local root dir
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  dir="${CAPTURE_DIR:-$root/captures}"
  mkdir -p "$dir"
  printf '%s\n' "$dir"
}
