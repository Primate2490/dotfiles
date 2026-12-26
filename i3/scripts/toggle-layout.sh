#!/usr/bin/env bash
set -euo pipefail

cur=$(setxkbmap -query | awk '/layout:/{print $2; exit}')
if [ "$cur" = "ru" ]; then
  setxkbmap us
else
  setxkbmap ru
fi
