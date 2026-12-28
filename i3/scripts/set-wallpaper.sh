#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
state="$root/i3/current-wallpaper"
wall_dir=$("$root/scripts/wallpaper-dir.sh" 2>/dev/null || printf '%s\n' "${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}")
wall=""

# Match the active theme when falling back to a solid color
fallback_bg="#2e3440"
if [ -f "$root/themes/current" ]; then
  theme_name=$(<"$root/themes/current")
  theme_file="$root/themes/$theme_name.env"
  if [ -n "${theme_name:-}" ] && [ -f "$theme_file" ]; then
    # shellcheck disable=SC1090
    . "$theme_file"
    fallback_bg="${BG:-$fallback_bg}"
  fi
fi

# Make sure xrandr selected the right mode before sizing/scaling the wallpaper.
if [ -f "$root/scripts/display-setup.sh" ]; then
  bash "$root/scripts/display-setup.sh" || true
fi

# Current RandR mode (the line marked with '*'), used to verify root geometry.
target_geometry=""
if command -v xrandr >/dev/null 2>&1; then
  target_geometry=$(xrandr --query 2>/dev/null | awk '/^[0-9]+x[0-9]+/ && $2 ~ /\*/ { print $1; exit }' || true)
fi

screen_geometry() {
  if command -v xdotool >/dev/null 2>&1; then
    read -r w h < <(xdotool getdisplaygeometry 2>/dev/null) || return 1
    printf '%sx%s\n' "$w" "$h"
    return 0
  fi
  return 1
}

# Wait until the root window matches the applied xrandr mode (boot/VM race).
if [ -n "$target_geometry" ] && command -v xdotool >/dev/null 2>&1; then
  for _ in $(seq 1 12); do
    if [ "$(screen_geometry || true)" = "$target_geometry" ]; then
      break
    fi
    sleep 0.5
  done
fi

# 1) Use last selected wallpaper (if it still exists)
if [ -f "$state" ]; then
  saved=$(<"$state")
  if [ -n "${saved:-}" ] && [ -f "$saved" ]; then
    wall="$saved"
  fi
fi

# 2) Pick the first image from the wallpaper directory
if [ -z "$wall" ] && [ -d "$wall_dir" ]; then
  wall=$(find "$wall_dir" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    | sort | head -n 1)
fi

apply_wallpaper() {
  if [ -n "$wall" ] && command -v feh >/dev/null 2>&1; then
    # --bg-fill scales/crops the image to the exact current screen resolution.
    if feh --no-fehbg --bg-fill "$wall" >/dev/null 2>&1; then
      return 0
    fi
  fi

  # Fallback: solid color (no wallpaper, or feh missing/failed)
  if command -v xsetroot >/dev/null 2>&1; then
    xsetroot -solid "$fallback_bg" >/dev/null 2>&1 || true
    return 0
  fi

  return 1
}

apply_wallpaper || exit 0

# Re-apply once after a short delay to catch late xrandr/root-size changes on boot.
(
  sleep 2
  apply_wallpaper
) >/dev/null 2>&1 & disown || true
