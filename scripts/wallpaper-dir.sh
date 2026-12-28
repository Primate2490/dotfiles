#!/usr/bin/env bash
# Resolve the wallpaper directory without hardcoding machine-specific paths.
# Order: WALLPAPER_DIR -> ~/Pictures/wallpapers -> dir of i3/current-wallpaper.
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
state="$root/i3/current-wallpaper"

for dir in "${WALLPAPER_DIR:-}" "$HOME/Pictures/wallpapers"; do
  if [ -n "$dir" ] && [ -d "$dir" ]; then
    printf '%s\n' "$dir"
    exit 0
  fi
done

if [ -f "$state" ]; then
  saved=$(<"$state")
  if [ -n "${saved:-}" ]; then
    dir=$(dirname -- "$saved")
    if [ -d "$dir" ]; then
      printf '%s\n' "$dir"
      exit 0
    fi
  fi
fi

exit 1
