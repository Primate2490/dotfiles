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
print_group "Required (core)" i3 polybar rofi alacritty feh xrandr pactl setxkbmap ibus zsh python3
print_group "Applications" nvim librewolf libreoffice protonvpn
print_group "Recommended" picom nmcli pavucontrol i3lock xss-lock mpd mpc playerctl convert
print_group "Optional utilities" nm-applet dex i3-autolayout scrot maim import xclip xdotool notify-send clipmenu greenclip copyq nmtui

print_group "Greeter (LightDM GTK)" lightdm-gtk-greeter dm-tool

printf '\nShell:\n'
if [ -d "$HOME/.oh-my-zsh" ]; then
  printf '  [ok]   Oh My Zsh installed\n'
else
  printf '  [miss] Oh My Zsh not found (re-run ~/.config/.../install.sh)\n'
fi
user_name="${USER:-$(id -un)}"
case "$(getent passwd "$user_name" | cut -d: -f7 || true)" in
  */zsh) printf '  [ok]   zsh is the default shell\n' ;;
  *)     printf '  [miss] Default shell is not zsh (run: sudo chsh -s /usr/bin/zsh %s)\n' "$user_name" ;;
esac

printf '\nFonts/icons:\n'
if have fc-match; then
  matched=$(fc-match 'JetBrainsMono Nerd Font Mono' --format='%{family}\n' 2>/dev/null || true)
  printf '  JetBrainsMono Nerd Font Mono -> %s\n' "${matched:-not installed}"
fi
if [ -f /etc/fonts/conf.d/99-rice-jetbrains-mono.conf ]; then
  printf '  [ok]   System default font config installed\n'
else
  printf '  [miss] System default font config (re-run install.sh)\n'
fi

printf '\nServices:\n'
if systemctl is-enabled --quiet mpd.service 2>/dev/null; then
  printf '  [ok]   System mpd.service enabled\n'
else
  printf '  [miss] System mpd.service not enabled (run: sudo systemctl enable --now mpd)\n'
fi
if [ -f /etc/lightdm/rice-display-auto.sh ]; then
  printf '  [ok]   Automatic greeter display setup installed\n'
else
  printf '  [miss] Automatic greeter display setup missing; re-run ~/.config/scripts/install-greeter.sh\n'
fi

printf '\nGreeter theme:\n'
if [ -f /etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf ] && \
   [ -f /usr/share/themes/rice-greeter/gtk-3.0/gtk.css ]; then
  printf '  [ok]   Rice greeter installed (next login / dm-tool switch-to-greeter)\n'
else
  printf '  [miss] Run ~/.config/scripts/install-greeter.sh to theme the login screen.\n'
fi
