#!/usr/bin/env bash
set -euo pipefail

have() { command -v "$1" >/dev/null 2>&1; }

print_group() {
  local title="$1"; shift
  printf '\n%s\n' "$title"
  local name
  for name in "$@"; do
    if have "$name"; then
      printf '  [ok]   %s\n' "$name"
    else
      printf '  [miss] %s\n' "$name"
    fi
  done
}

printf 'Dependency check for this i3 rice\n'
print_group "Required (core)" i3 polybar rofi alacritty feh xrandr pactl setxkbmap
print_group "Recommended" picom nmcli i3lock xss-lock mpd mpc playerctl
print_group "Optional utilities" nm-applet dex i3-autolayout scrot maim import xclip xdotool notify-send clipmenu greenclip copyq nmtui

print_group "Greeter (LightDM GTK)" lightdm-gtk-greeter dm-tool

printf '\nFonts/icons:\n'
printf '  - Install a Nerd Font (JetBrainsMono Nerd Font recommended) for Polybar/Rofi icons.\n'

printf '\nGreeter theme:\n'
if [ -f /etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf ] && \
   [ -f /usr/share/themes/rice-greeter/gtk-3.0/gtk.css ]; then
  printf '  [ok]   Rice greeter installed (next login / dm-tool switch-to-greeter)\n'
else
  printf '  [miss] Run ~/.config/scripts/install-greeter.sh to theme the login screen.\n'
fi
if [ -f /etc/lightdm/lightdm.conf.d/99-rice.conf ] && \
   [ -x /etc/lightdm/rice-display-setup.sh ]; then
  printf '  [ok]   Greeter display setup installed (full-screen geometry)\n'
else
  printf '  [miss] Greeter display setup missing; re-run ~/.config/scripts/install-greeter.sh\n'
fi
