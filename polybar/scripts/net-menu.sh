#!/usr/bin/env bash
set -euo pipefail

rofi_menu() {
  rofi -dmenu -i -p "󰤨" -mesg "Network" -theme-str 'window { width: 40%; } listview { lines: 12; }'
}

notify() { rofi -e "$1" >/dev/null 2>&1 || true; }

if ! command -v nmcli >/dev/null 2>&1; then
  notify "NetworkManager (nmcli) is not installed."
  exit 0
fi

wifi_radio=$(nmcli -t -f WIFI g 2>/dev/null || echo "unknown")

menu() {
  echo "󰑐  Scan / Refresh"
  if [ "$wifi_radio" = "enabled" ]; then
    echo "󰖪  Disable Wi-Fi"
  else
    echo "󰖩  Enable Wi-Fi"
  fi
  echo "󰑓  Open nmtui"
  echo "──────────"

  # Active/saved connections
  while IFS=: read -r name type; do
    [ -n "$name" ] || continue
    case "$type" in
      wifi) echo "󱛃  Saved: $name" ;;
      ethernet|"802-3-ethernet") echo "󰈀  Saved: $name" ;;
    esac
  done < <(nmcli -t -f NAME,TYPE connection show 2>/dev/null)

  # Wi-Fi networks
  if [ "$wifi_radio" = "enabled" ]; then
    echo "──────────"
    nmcli -t -f IN-USE,SSID,SECURITY,SIGNAL dev wifi list --rescan yes 2>/dev/null | awk -F: '
      NF {
        inuse=$1; ssid=$2; sec=$3; sig=$4;
        gsub(/^ +| +$/, "", ssid);
        if (ssid=="" || ssid=="--") next;
        icon = (inuse=="*") ? "" : "";
        lock = (sec=="" || sec=="--") ? "" : "";
        printf "%s  %s  [%s %s%%]\n", icon, ssid, lock, sig;
      }' | awk '!seen[$0]++'
  fi
}

choice=$(menu | rofi_menu) || exit 0

case "$choice" in
  "󰑐  Scan / Refresh")
    exec "$0" ;;
  "󰖪  Disable Wi-Fi")
    nmcli radio wifi off ;;
  "󰖩  Enable Wi-Fi")
    nmcli radio wifi on ;;
  "󰑓  Open nmtui")
    exec alacritty -e nmtui ;;
  "󱛃  Saved: "*)
    name="${choice#󱛃  Saved: }"
    nmcli connection up id "$name" >/dev/null 2>&1 || notify "Failed to connect: $name" ;;
  "󰈀  Saved: "*)
    name="${choice#󰈀  Saved: }"
    nmcli connection up id "$name" >/dev/null 2>&1 || notify "Failed to connect: $name" ;;
  "  "*|"  "*)
    # format: "<icon>  <ssid>  [<lock> <sig>%]"
    rest="${choice#*  }"
    ssid="${rest%%  \[*}"
    meta="${rest##*\[}"
    meta="${meta%\]}"
    lock="${meta%% *}"
    if nmcli -t -f NAME,TYPE connection show | grep -Fxq "${ssid}:802-11-wireless" || nmcli -t -f NAME connection show | grep -Fxq "$ssid"; then
      nmcli connection up id "$ssid" >/dev/null 2>&1 || notify "Failed to connect: $ssid"
    elif [ "$lock" = "" ]; then
      nmcli dev wifi connect "$ssid" >/dev/null 2>&1 || notify "Failed to connect: $ssid"
    else
      pass=$(rofi -dmenu -password -p "" -mesg "Password for $ssid" -theme-str 'window {width: 30%;} listview {lines:0;} mainbox {children:[inputbar,message];}') || exit 0
      [ -n "$pass" ] || exit 0
      nmcli dev wifi connect "$ssid" password "$pass" >/dev/null 2>&1 || notify "Failed to connect: $ssid"
    fi
    ;;
esac
