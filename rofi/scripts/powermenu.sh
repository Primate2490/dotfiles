#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"

options=$'  Lock\n󰍃  Logout\n󰤄  Suspend\n󰜉  Reboot\n  Shutdown'
if command -v dm-tool >/dev/null 2>&1; then
  options=$'  Lock\n󰍃  Logout\n󰀓  Switch user\n󰤄  Suspend\n󰜉  Reboot\n  Shutdown'
fi

choice=$(printf '%s\n' "$options" | rofi -dmenu -i -p "" -mesg "Power" \
  -theme-str 'window { width: 20%; } listview { lines: 6; }') || exit 0

case "$choice" in
  "  Lock")       exec "$root/i3/scripts/lock.sh" ;;
  "󰍃  Logout")     i3-msg exit >/dev/null ;;
  "󰀓  Switch user")
    if ! dm-tool switch-to-greeter >/dev/null 2>&1; then
      rofi -e "Could not switch to the login greeter." >/dev/null 2>&1 || true
    fi
    ;;
  "󰤄  Suspend")    systemctl suspend ;;
  "󰜉  Reboot")     systemctl reboot ;;
  "  Shutdown")   systemctl poweroff ;;
esac
