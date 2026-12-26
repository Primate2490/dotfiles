#!/usr/bin/env bash
set -euo pipefail

if ! command -v mpc >/dev/null 2>&1; then
  echo "%{F#888888}󰝛 mpd%{F-}"
  exit 0
fi

status=$(mpc -f '%artist% - %title%' status 2>/dev/null || true)
if [ -z "$status" ]; then
  echo "󰝛 mpd off"
  exit 0
fi

line1=$(echo "$status" | sed -n '1p')
line2=$(echo "$status" | sed -n '2p')

if echo "$line2" | grep -q '\[playing\]'; then
  icon="󰐊"
elif echo "$line2" | grep -q '\[paused\]'; then
  icon="󰏤"
else
  echo "󰝛 stopped"
  exit 0
fi

# Trim long titles
if [ ${#line1} -gt 36 ]; then
  line1="${line1:0:35}…"
fi

echo "$icon $line1"
