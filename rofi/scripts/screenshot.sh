#!/usr/bin/env bash
set -euo pipefail

dir="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
mkdir -p "$dir"
file="$dir/screenshot-$(date +%Y%m%d-%H%M%S).png"

have() { command -v "$1" >/dev/null 2>&1; }

# pick tool
if have maim; then
  tool=maim
elif have scrot; then
  tool=scrot
elif have import; then
  tool=import
else
  if command -v rofi >/dev/null 2>&1; then
    rofi -e "No screenshot tool found.\nInstall one of: maim, scrot, imagemagick (import)." >/dev/null 2>&1 || true
  else
    printf '%s\n' "No screenshot tool found. Install maim, scrot, or imagemagick." >&2
  fi
  exit 1
fi

mode="${1:-menu}"
case "$mode" in
  full)   choice="󰹑  Full screen" ;;
  area)   choice="󰩭  Select area" ;;
  window) choice="󰖯  Active window" ;;
  menu|"")
    options=$'󰹑  Full screen\n󰩭  Select area\n󰖯  Active window'
    choice=$(printf '%s\n' "$options" | rofi -dmenu -i -p "" -mesg "Screenshot" \
      -theme-str 'window { width: 20%; } listview { lines: 3; }') || exit 0
    ;;
  *) echo "Usage: screenshot.sh [menu|full|area|window]" >&2; exit 2 ;;
esac

case "$tool:$choice" in
  maim:"󰹑  Full screen")   maim "$file" ;;
  maim:"󰩭  Select area")   maim -s "$file" ;;
  maim:"󰖯  Active window") maim -i "$(xdotool getactivewindow 2>/dev/null || echo 0)" "$file" 2>/dev/null || maim "$file" ;;
  scrot:"󰹑  Full screen")  scrot "$file" ;;
  scrot:"󰩭  Select area")  scrot -s -f "$file" 2>/dev/null || scrot -s "$file" ;;
  scrot:"󰖯  Active window") scrot -u "$file" ;;
  import:"󰹑  Full screen") import -window root "$file" ;;
  import:"󰩭  Select area") import "$file" ;;
  import:"󰖯  Active window") import -window "$(xdotool getactivewindow 2>/dev/null || echo root)" "$file" ;;
  *) exit 0 ;;
esac

# copy to clipboard if possible
if have xclip; then
  xclip -selection clipboard -t image/png -i "$file" >/dev/null 2>&1 || true
elif have wl-copy; then
  wl-copy < "$file" >/dev/null 2>&1 || true
fi

# notify (best-effort, no hard dep)
if command -v notify-send >/dev/null 2>&1; then
  notify-send "Screenshot saved" "$file" >/dev/null 2>&1 || true
fi

printf '%s\n' "$file"
