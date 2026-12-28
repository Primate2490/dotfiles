#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
wall_dir=$("$root/scripts/wallpaper-dir.sh" 2>/dev/null || printf '%s\n' "${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}")
state="$root/i3/current-wallpaper"

if [ ! -d "$wall_dir" ]; then
  rofi -e "Wallpaper directory not found: $wall_dir\nSet WALLPAPER_DIR or create it and add images." >/dev/null 2>&1 || true
  exit 0
fi

choice=$(find "$wall_dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.jpeg' -o -iname '*.webp' \) -print | sort | while IFS= read -r f; do
  printf '%s\0icon\x1f%s\n' "$f" "$f"
done | rofi -dmenu -i -show-icons -p "" -mesg "Pick a wallpaper ($wall_dir)" -theme-str '
  window { width: 62%; }
  mainbox { spacing: 12px; }
  listview { lines: 4; columns: 4; spacing: 10px; flow: horizontal; fixed-columns: true; }
  element { padding: 10px; border-radius: 12px; }
  element-icon { size: 6.5em; horizontal-align: 0.5; }
  element-text { enabled: false; }
')

[ -n "${choice:-}" ] || exit 0

printf '%s\n' "$choice" > "$state"
feh --bg-fill "$choice"

# Keep the greeter wallpaper in sync when the rice greeter is installed
if [ -f /etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf ] && sudo -n true 2>/dev/null; then
  "$root/scripts/install-greeter.sh" >/dev/null 2>&1 || true
fi
