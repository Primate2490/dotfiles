#!/usr/bin/env bash
set -euo pipefail

killall -q polybar 2>/dev/null || true
while pgrep -x polybar >/dev/null; do sleep 0.2; done

# Allow manual override: MONITOR=HDMI-1 ~/.config/polybar/launch.sh
if [ -z "${MONITOR:-}" ]; then
  if command -v xrandr >/dev/null 2>&1; then
    MONITOR=$(xrandr --query | awk '/ connected primary/{print $1; exit} / connected/{print $1; exit}')
  fi
fi

export MONITOR
exec polybar main
