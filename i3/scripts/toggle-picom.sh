#!/usr/bin/env bash
set -euo pipefail

if pgrep -x picom >/dev/null 2>&1; then
  pkill -x picom
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "Picom disabled" "Compositor stopped (useful for VMs/low-end HW)" >/dev/null 2>&1 || true
  fi
else
  if command -v picom >/dev/null 2>&1; then
    picom -b >/dev/null 2>&1 &
    disown || true
    if command -v notify-send >/dev/null 2>&1; then
      notify-send "Picom enabled" >/dev/null 2>&1 || true
    fi
  fi
fi
