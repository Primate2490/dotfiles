#!/usr/bin/env bash
set -euo pipefail

have() { command -v "$1" >/dev/null 2>&1; }

if have clipmenu; then
  exec clipmenu
fi

if have greenclip; then
  exec rofi -modi "clipboard:greenclip print" -show clipboard -run-command '{cmd}'
fi

if have copyq; then
  exec copyq show
fi

msg="No clipboard manager found.\nInstall one of: clipmenu, greenclip, copyq."
if have rofi; then
  rofi -e "$msg" >/dev/null 2>&1 || true
else
  printf '%b\n' "$msg" >&2
fi
