#!/usr/bin/env bash
set -euo pipefail

root="$HOME/.config"
state="$root/i3/current-wallpaper"
wall_dir=$("$root/scripts/wallpaper-dir.sh" 2>/dev/null || printf '%s\n' "${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}")
wall=""

# Match the active theme when falling back to a solid color
fallback_bg="#2e3440"
if [ -f "$HOME/.config/themes/current" ]; then
  theme_name=$(<"$HOME/.config/themes/current")
  theme_file="$HOME/.config/themes/$theme_name.env"
  if [ -n "${theme_name:-}" ] && [ -f "$theme_file" ]; then
    # shellcheck disable=SC1090
    . "$theme_file"
    fallback_bg="${BG:-$fallback_bg}"
  fi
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
    feh --no-fehbg --bg-fill "$wall" >/dev/null 2>&1 || true
    return 0
  fi

  # Fallback: solid color (no bundled wallpaper required)
  if [ -z "$wall" ] && command -v xsetroot >/dev/null 2>&1; then
    xsetroot -solid "$fallback_bg" >/dev/null 2>&1 || true
    return 0
  fi

  return 1
}

# Wait briefly for display geometry to settle (boot/VM race with xrandr/i3 startup).
if command -v xrandr >/dev/null 2>&1; then
  for _ in 1 2 3 4 5 6 7 8; do
    if xrandr --query 2>/dev/null | grep -Eq ' connected (primary )?[0-9]+x[0-9]+'; then
      break
    fi
    sleep 1
  done
  # Give xrandr mode changes a moment to update the root window size.
  sleep 1
fi

apply_wallpaper || exit 0

# Re-apply once after a short delay to catch late xrandr/root-size changes on boot.
(
  sleep 2
  apply_wallpaper
) >/dev/null 2>&1 & disown || true
