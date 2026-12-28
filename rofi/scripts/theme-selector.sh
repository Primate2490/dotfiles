#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
current=""
[ -f "$root/themes/current" ] && current=$(<"$root/themes/current")

choice=$(find "$root/themes" -maxdepth 1 -type f -name '*.env' -printf '%f\n' \
  | sed 's/\.env$//' | sort | while IFS= read -r name; do
      if [ "$name" = "$current" ]; then
        printf '● %s\n' "$name"
      else
        printf '  %s\n' "$name"
      fi
    done \
  | rofi -dmenu -i -p "" -mesg "Current theme: ${current:-none}" \
    -theme-str 'window { width: 24%; } listview { lines: 8; }')

[ -n "${choice:-}" ] || exit 0
choice="${choice#● }"
choice="${choice#  }"
"$root/scripts/apply-theme.sh" "$choice"
