#!/usr/bin/env bash
# Install the generated rice theme into the LightDM GTK greeter.
# Run after switching themes or wallpapers: ~/.config/scripts/install-greeter.sh
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
theme_dir="/usr/share/themes/rice-greeter"
conf_dir="/etc/lightdm/lightdm-gtk-greeter.conf.d"
conf_file="$conf_dir/99-rice.conf"
lightdm_conf_dir="/etc/lightdm/lightdm.conf.d"
lightdm_conf_file="$lightdm_conf_dir/99-rice.conf"
display_setup_src="$root/scripts/greeter-display-setup.sh"
display_setup_dest="/etc/lightdm/rice-display-setup.sh"
display_auto_src="$root/scripts/display-setup.sh"
display_auto_dest="/etc/lightdm/rice-display-auto.sh"
display_local="$root/i3/display.local.sh"
bg_dest="$theme_dir/background"

tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.bg.jpg"' EXIT

# Generate greeter assets from the active theme if needed
if [ ! -f "$root/greeter/theme.css" ] || [ ! -f "$root/greeter/lightdm-gtk-greeter.conf" ]; then
  current=""
  [ -f "$root/themes/current" ] && current=$(<"$root/themes/current")
  if [ -z "$current" ]; then
    echo "No theme selected; run $root/scripts/apply-theme.sh <theme> first." >&2
    exit 1
  fi
  RICE_GREETER_NO_INSTALL=1 "$root/scripts/apply-theme.sh" "$current"
fi

if ! command -v lightdm-gtk-greeter >/dev/null 2>&1; then
  echo "lightdm-gtk-greeter is not installed (this rice's greeter targets LightDM GTK)." >&2
  exit 1
fi

if [ "$(id -u)" -eq 0 ]; then
  as_root() { "$@"; }
else
  command -v sudo >/dev/null 2>&1 || { echo "Root privileges required (sudo not found)." >&2; exit 1; }
  as_root() { sudo "$@"; }
fi

bg_color="#2e3440"
current=""
[ -f "$root/themes/current" ] && current=$(<"$root/themes/current")
if [ -n "$current" ] && [ -f "$root/themes/$current.env" ]; then
  # shellcheck disable=SC1090
  . "$root/themes/$current.env"
  bg_color="$BG"
fi

# Copy the desktop wallpaper to a world-readable path: the greeter runs as
# lightdm and cannot read files inside a 0700 home directory.
wallpaper=""
state="$root/i3/current-wallpaper"
if [ -f "$state" ]; then
  saved=$(<"$state")
  if [ -n "${saved:-}" ] && [ -f "$saved" ]; then
    wallpaper="$saved"
  fi
fi
if [ -z "$wallpaper" ]; then
  wall_dir=$("$root/scripts/wallpaper-dir.sh" 2>/dev/null || printf '%s\n' "${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}")
  if [ -d "$wall_dir" ]; then
    wallpaper=$(find "$wall_dir" -maxdepth 1 -type f \
      \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
      -print 2>/dev/null | sort | head -n 1 || true)
  fi
fi

as_root install -d -m 755 "$theme_dir/gtk-3.0" "$conf_dir" "/etc/lightdm"
as_root install -m 644 "$root/greeter/index.theme" "$theme_dir/index.theme"
as_root install -m 644 "$root/greeter/theme.css" "$theme_dir/gtk-3.0/gtk.css"

if [ -n "$wallpaper" ]; then
  bg_source="$wallpaper"
  # Match the greeter background resolution to the active screen so the login
  # screen uses the same crop as the desktop wallpaper (feh --bg-fill).
  if [ -n "${DISPLAY:-}" ] && command -v xrandr >/dev/null 2>&1 && command -v convert >/dev/null 2>&1; then
    geometry=$(xrandr --query 2>/dev/null | awk '/^[0-9]+x[0-9]+/ && $2 ~ /\*/ { print $1; exit }' || true)
    if [ -n "$geometry" ]; then
      if convert "$wallpaper" -resize "${geometry}^" -gravity center -extent "$geometry" "jpg:$tmp.bg.jpg" 2>/dev/null; then
        bg_source="$tmp.bg.jpg"
      fi
    fi
  fi
  as_root install -m 644 "$bg_source" "$bg_dest"
  greeter_bg="$bg_dest"
else
  as_root rm -f "$bg_dest"
  greeter_bg="$bg_color"
fi

sed "s|^background=.*|background=$greeter_bg|" "$root/greeter/lightdm-gtk-greeter.conf" > "$tmp"
as_root install -m 644 "$tmp" "$conf_file"

# Set the display mode before the greeter starts so lightdm-gtk-greeter sees
# the final screen size and sizes its full-screen window accordingly.
# Auto-detection is the default; display.local.sh remains an optional override.
if [ -f "$display_setup_src" ] && [ -f "$display_auto_src" ]; then
  as_root install -d -m 755 "$lightdm_conf_dir"
  as_root install -m 755 "$display_setup_src" "$display_setup_dest"
  as_root install -m 755 "$display_auto_src" "$display_auto_dest"
  display_cmd="$display_setup_dest"
  if [ -f "$display_local" ]; then
    display_cmd="$display_setup_dest \"$display_local\""
  fi
  cat > "$tmp" <<CONF
# Deployed by scripts/install-greeter.sh
[Seat:*]
greeter-session=lightdm-gtk-greeter
display-setup-script=$display_cmd
CONF
  as_root install -m 644 "$tmp" "$lightdm_conf_file"
fi

printf 'Greeter installed:\n'
printf '  Theme:      %s\n' "$theme_dir"
printf '  Config:     %s\n' "$conf_file"
printf '  Background: %s\n' "$greeter_bg"
if [ -f "$display_setup_src" ]; then
  printf '  Display:    %s + %s (display-setup-script in %s)\n' "$display_setup_dest" "$display_auto_dest" "$lightdm_conf_file"
fi
printf 'Applies at the next login (preview without logging out: dm-tool switch-to-greeter).\n'
