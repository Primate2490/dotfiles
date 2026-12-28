#!/usr/bin/env bash
set -euo pipefail

# Prefer NetworkManager when it's running
if command -v nmcli >/dev/null 2>&1; then
  if nmcli -t -f RUNNING g 2>/dev/null | grep -q '^running$'; then
    active=$(nmcli -t -f TYPE,STATE,NAME,DEVICE connection show --active 2>/dev/null | grep -E '^[^:]+:activated:' | head -n1 || true)
    if [ -n "$active" ]; then
      type=${active%%:*}
      rest=${active#*:}
      rest=${rest#*:}
      name=${rest%:*}
      name=${name//\\:/:}
      case "$type" in
        *wireless*|wifi)
          sig=$(nmcli -t -f IN-USE,SIGNAL dev wifi list 2>/dev/null | awk -F: '$1=="*"{print $2; exit}')
          icon="󰤨"
          if [ -n "${sig:-}" ]; then
            if [ "$sig" -lt 25 ]; then icon="󰤟"
            elif [ "$sig" -lt 50 ]; then icon="󰤢"
            elif [ "$sig" -lt 75 ]; then icon="󰤥"
            fi
          fi
          echo "$icon $name"
          ;;
        *ethernet*|*wired*) echo "󰈀 ${name:-wired}" ;;
        vpn|wireguard)      echo "󰦝 ${name:-vpn}" ;;
        *)                  echo "󰛳 ${name:-connected}" ;;
      esac
      exit 0
    fi

    wifi=$(nmcli -t -f WIFI g 2>/dev/null || true)
    if [ "$wifi" = "disabled" ]; then
      echo "󰖪 wifi off"
      exit 0
    fi
    # NM is running but no active connection; fall through to generic check
  fi
fi

# Fallback: detect any non-loopback interface with an IPv4/IPv6 address
iface=$(ip -o -4 addr show up scope global 2>/dev/null | awk '{print $2; exit}')
if [ -z "$iface" ]; then
  iface=$(ip -o -6 addr show up scope global 2>/dev/null | awk '{print $2; exit}')
fi

if [ -n "$iface" ]; then
  if [[ "$iface" == wl* || "$iface" == wlan* ]]; then
    echo "󰤨 $iface"
  else
    echo "󰈀 $iface"
  fi
  exit 0
fi

echo "󰤭 offline"
