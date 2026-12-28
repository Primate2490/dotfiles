#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
readme="$root/README.md"

# Quick, lightweight cheatsheet (no parsing dependency beyond sed/awk)
text=$(cat <<'TXT'
Super+Enter        Terminal (Alacritty)
Super+b            Browser (LibreWolf)
Super+m            Music player (ncmpcpp, floating)
Super+d            App launcher (Rofi)
Super+Shift+d      Run command (Rofi)
Super+Shift+t      Theme selector
Super+Shift+w      Wallpaper selector
Super+Shift+x      Power menu
Super+Shift+s      Quick settings
Super+Shift+v      Clipboard menu (if installed)
Super+Shift+m      Toggle picom (VM/low-end)
Print              Screenshot menu
Shift+Print        Screenshot area
Super+Print        Screenshot active window
Super+Space        Toggle keyboard layout (US/RU)
Super+f            Fullscreen toggle
Super+c            Close window
Super+1..0         Workspaces
Super+Shift+1..0   Move window to workspace
Super+r            Resize mode
TXT
)

choice=$(printf '%s\n' "$text" | rofi -dmenu -i -p "󰌌" -mesg "Keybinds (Enter to open README)" \
  -theme-str 'window {width: 45%;} listview {lines: 15;}') || exit 0

if [ -n "$choice" ] && [ -f "$readme" ]; then
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$readme" >/dev/null 2>&1 &
  fi
fi
