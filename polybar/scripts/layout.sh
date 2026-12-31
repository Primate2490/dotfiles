#!/usr/bin/env bash
set -euo pipefail

layout=$(setxkbmap -query | awk '/layout:/{print $2; exit}')
case "$layout" in
  ru) echo "%{T2}󰌌%{T-} RU" ;;
  *)  echo "%{T2}󰌌%{T-} EN" ;;
esac
