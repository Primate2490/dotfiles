#!/usr/bin/env bash
# LightDM display-setup-script: apply the machine-specific display geometry
# before the greeter starts.
#
# lightdm-gtk-greeter creates one desktop-type window per monitor sized from
# the screen geometry it sees at startup (and on monitors-changed, not on plain
# RandR size-changed). If xrandr only runs after login (from i3), the greeter
# stays at Xorg's initial mode instead of filling the actual screen.
#
# Invoked by LightDM as root with DISPLAY and XAUTHORITY set. The optional
# argument is the path to the user's i3/display.local.sh.

display_script=${1:-}

if [ -z "${DISPLAY:-}" ]; then
  exit 0
fi

if [ -z "$display_script" ] || [ ! -f "$display_script" ]; then
  exit 0
fi

if ! command -v xrandr >/dev/null 2>&1; then
  printf 'rice-display-setup: xrandr not found, using Xorg default geometry\n' >&2
  exit 0
fi

# Xorg may still be probing outputs when LightDM runs this script.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if xrandr --query 2>/dev/null | grep -Eq ' connected'; then
    break
  fi
  sleep 0.5
done

if ! bash "$display_script"; then
  printf 'rice-display-setup: failed to apply %s\n' "$display_script" >&2
fi

# Let RandR resize the root window before the greeter queries the geometry.
sleep 0.5
exit 0
