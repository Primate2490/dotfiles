#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
lock_color="2e3440"

if [ -f "$root/themes/current" ]; then
  theme_name=$(<"$root/themes/current")
  theme_file="$root/themes/$theme_name.env"
  if [ -f "$theme_file" ]; then
    # shellcheck disable=SC1090
    . "$theme_file"
    lock_color="${BG#\#}"
  fi
fi

# xss-lock requires a foreground locker and expects the sleep-lock FD to be
# closed once the screen is locked (before suspend proceeds).
if [[ "${XSS_SLEEP_LOCK_FD:-}" =~ ^[0-9]+$ ]]; then
  eval "exec i3lock --nofork --color=\"$lock_color\" ${XSS_SLEEP_LOCK_FD}<&-"
else
  exec i3lock --nofork --color="$lock_color"
fi
