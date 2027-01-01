#!/usr/bin/env bash
set -euo pipefail

layout=$(setxkbmap -query | awk '/layout:/{print $2; exit}')
case "$layout" in
  *ru*) setxkbmap -layout us,ru ;;
  *)    setxkbmap -layout ru,us ;;
esac
