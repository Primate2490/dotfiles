#!/usr/bin/env bash
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
have() { command -v "$1" >/dev/null 2>&1; }

mpd_running() {
  systemctl is-active --quiet mpd.service 2>/dev/null || pgrep -x mpd >/dev/null 2>&1
}

toggle_mpd() {
  local action=start
  if mpd_running; then
    action=stop
    if have mpc; then mpc stop >/dev/null 2>&1 || true; fi
  fi

  if [ "$(id -u)" -eq 0 ]; then
    systemctl "$action" mpd.service
  elif sudo -n systemctl "$action" mpd.service >/dev/null 2>&1; then
    return 0
  elif systemctl "$action" mpd.service >/dev/null 2>&1; then
    return 0
  elif have alacritty; then
    alacritty --class mpd-service -e bash -c '
      sudo systemctl "$1" mpd.service || {
        printf "\nPress Enter to close..."
        read -r _
      }
    ' _ "$action" >/dev/null 2>&1 &
    disown || true
  elif have notify-send; then
    notify-send "MPD" "Run: sudo systemctl $action mpd.service" >/dev/null 2>&1 || true
  fi
}

# Current values (best-effort)
theme="unknown"; [ -f "$root/themes/current" ] && theme=$(<"$root/themes/current")
layout=$(setxkbmap -query 2>/dev/null | awk '/layout:/{print $2; exit}')
[ -n "${layout:-}" ] || layout="?"
if pgrep -x picom >/dev/null 2>&1; then picom_state="on"; else picom_state="off"; fi
if mpd_running; then mpd_state="on"; else mpd_state="off"; fi
vol="n/a"
mute="?"
if have pactl; then
  vol=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /%$/){print $i; exit}}' || true)
  mute=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | awk '{print $2; exit}' || true)
  [ -n "${vol:-}" ] || vol="n/a"
  [ -n "${mute:-}" ] || mute="?"
fi

menu() {
  cat <<MENU
  Theme: ${theme}
  Wallpaper
  Volume: ${vol} (${mute})
󰖁  Toggle mute
  Keyboard layout: ${layout}
󰍜  Toggle picom: ${picom_state}
󰎆  MPD: ${mpd_state} (start/stop)
󰌌  Keybinds cheatsheet
󰤨  Network settings
  Power menu
MENU
}

choice=$(menu | rofi -dmenu -i -p "" -mesg "Quick settings" -theme-str 'window { width: 34%; } listview { lines: 10; }') || exit 0

case "$choice" in
  "  Theme: "* )        exec "$root/rofi/scripts/theme-selector.sh" ;;
  "  Wallpaper")         exec "$root/rofi/scripts/wallpaper-selector.sh" ;;
  "󰖁  Toggle mute")      pactl set-sink-mute @DEFAULT_SINK@ toggle ;;
  "  Keyboard layout: "*) exec "$root/i3/scripts/toggle-layout.sh" ;;
  "󰍜  Toggle picom: "*)   exec "$root/i3/scripts/toggle-picom.sh" ;;
  "󰌌  Keybinds cheatsheet")
    exec "$root/rofi/scripts/cheatsheet.sh" ;;
  "󰤨  Network settings")
    if command -v nm-connection-editor >/dev/null 2>&1; then
      exec nm-connection-editor
    elif command -v nmtui >/dev/null 2>&1; then
      exec alacritty -e nmtui
    else
      exec rofi -e "Install nm-connection-editor (network-manager-applet) or nmtui."
    fi ;;
  "  Power menu")        exec "$root/rofi/scripts/powermenu.sh" ;;
  "󰎆  MPD: "*"(start/stop)")
    toggle_mpd
    ;;
  "  Volume: "*)         # quick volume presets
    preset=$(printf '%s\n' '20%' '35%' '50%' '65%' '80%' '100%' | rofi -dmenu -i -p "" -mesg "Set volume" -theme-str 'window {width: 18%;} listview {lines:6;}') || exit 0
    pactl set-sink-volume @DEFAULT_SINK@ "$preset" ;;
esac
