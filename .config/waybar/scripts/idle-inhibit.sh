#!/usr/bin/env bash
# ==============================================================================
# Idle Inhibit Toggle / Status for Waybar
#
# Holds a logind "idle" inhibitor while paused. hypridle honours systemd idle
# inhibitors (ignore_systemd_inhibit = false), so dimming, locking and
# monitor-off are all suspended until the inhibitor is released.
#
# Usage:
#   idle-inhibit.sh status   # Print Waybar JSON for custom/idle
#   idle-inhibit.sh toggle   # Pause / resume idle handling
# ==============================================================================
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypridle_paused_${UID}"
WAYBAR_SIGNAL=9

is_paused() {
    [[ -f "$STATE_FILE" ]] || return 1
    local pid
    pid=$(cat "$STATE_FILE" 2>/dev/null || true)
    [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null
}

notify_waybar() {
    pkill -RTMIN+"$WAYBAR_SIGNAL" waybar 2>/dev/null || true
}

case "${1:-status}" in
    status)
        if is_paused; then
            printf '{"text":"󰏤","alt":"paused","tooltip":"Idle: PAUSED (no dim / lock / monitor-off)\\nClick to resume","class":"paused"}\n'
        else
            printf '{"text":"󰒲","alt":"active","tooltip":"Idle: Active\\n• Dim 5m\\n• Lock 15m\\n• Monitors off 20m\\nClick to pause","class":"active"}\n'
        fi
        ;;
    toggle)
        if is_paused; then
            pid=$(cat "$STATE_FILE")
            kill "$pid" 2>/dev/null || true
            rm -f "$STATE_FILE"
            notify-send -a "Idle" -i alarm-symbolic "Idle Resumed" "Screen will dim/lock again per schedule" -t 2000
        else
            systemd-inhibit \
                --what=idle \
                --who="Waybar Idle Toggle" \
                --why="Idle handling paused from Waybar" \
                --mode=block \
                sleep infinity &
            echo "$!" > "$STATE_FILE"
            notify-send -a "Idle" -i alarm-symbolic "Idle Paused" "Screen will not dim, lock or turn off" -t 2000
        fi
        notify_waybar
        ;;
    *)
        echo "Usage: $0 {status|toggle}" >&2
        exit 2
        ;;
esac
