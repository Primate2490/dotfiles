#!/usr/bin/env bash
# LightDM display-setup-script: apply the display mode before the greeter starts.
#
# lightdm-gtk-greeter creates one desktop-type window per monitor sized from
# the screen geometry it sees at startup (and on monitors-changed, not on plain
# RandR size-changed). If xrandr only runs after login (from i3), the greeter
# stays at Xorg's initial/preferred mode instead of filling the actual screen.
#
# Invoked by LightDM as root with DISPLAY and XAUTHORITY set. The optional
# argument is the path to the user's i3/display.local.sh override.
set -euo pipefail

display_script=${1:-}
auto_script="$(dirname -- "$0")/rice-display-auto.sh"

[ -n "${DISPLAY:-}" ] || exit 0

if [ -n "$display_script" ] && [ -f "$display_script" ]; then
  bash "$display_script" || printf 'rice-display-setup: failed to apply %s\n' "$display_script" >&2
elif [ -f "$auto_script" ]; then
  bash "$auto_script" || printf 'rice-display-setup: auto mode selection failed\n' >&2
fi

# Let RandR resize the root window before the greeter queries the geometry.
sleep 0.5
exit 0
