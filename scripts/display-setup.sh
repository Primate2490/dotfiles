#!/usr/bin/env bash
# Apply the best available xrandr mode automatically before the greeter/i3 start.
# A machine-specific ~/.config/i3/display.local.sh still takes precedence if present.
set -euo pipefail

root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
local_script="$root/i3/display.local.sh"
preferred_mode="${RICE_DISPLAY_MODE:-1920x1080}"

[ -n "${DISPLAY:-}" ] || exit 0
command -v xrandr >/dev/null 2>&1 || exit 0

# Xorg may still be probing outputs when LightDM / i3 starts.
query=""
for _ in $(seq 1 20); do
  query=$(xrandr --query 2>/dev/null || true)
  if grep -Eq ' connected' <<<"$query"; then
    break
  fi
  sleep 0.5
done
[ -n "$query" ] || exit 0

# Manual override for unusual monitor layouts (kept from the old rice).
if [ -f "$local_script" ]; then
  bash "$local_script"
  sleep 0.5
  exit 0
fi

# Pick the best mode for an output: the preferred 1920x1080 if available,
# otherwise the largest sane mode (avoid 4K/5K modes advertised by virtual GPUs).
best_mode_for() {
  local output=$1 modes
  modes=$(awk -v out="$output" '
    $1 == out && $2 == "connected" { active = 1; next }
    active && /^[[:space:]]/ {
      if ($1 ~ /^[0-9]+x[0-9]+$/) print $1, ($2 + 0)
      next
    }
    active { exit }
  ' <<<"$query")
  [ -n "$modes" ] || return 0

  if awk -v want="$preferred_mode" '{ if ($1 == want) found = 1 } END { exit !found }' <<<"$modes"; then
    printf '%s\n' "$preferred_mode"
    return 0
  fi

  awk '
    {
      split($1, wh, "x"); w = wh[1] + 0; h = wh[2] + 0; rate = $2 + 0
      score = w * h
      # Virtual GPUs often list huge modes that are slow or unsupported.
      if (w > 2560 || h > 1440) score *= 0.3
      # Prefer common desktop aspect ratios and normal refresh rates.
      ar = w / h
      if (ar >= 1.5 && ar <= 1.9) score *= 1.2
      if (rate >= 55 && rate <= 75) score *= 1.05
      if (score > best) { best = score; result = $1 }
    }
    END { if (result != "") print result }
  ' <<<"$modes"
}

outputs=$(awk '$2 == "connected" { print $1 }' <<<"$query")
[ -n "$outputs" ] || exit 0

primary_set=0
if grep -Eq ' connected primary ' <<<"$query"; then
  primary_set=1
fi
while IFS= read -r output; do
  [ -n "$output" ] || continue
  mode=$(best_mode_for "$output")
  [ -n "$mode" ] || continue

  # Skip mode changes for outputs already at the target mode (i3 reloads must
  # not flicker), but still assign a primary output if none is set.
  current=$(awk -v out="$output" '
    $1 == out && $2 == "connected" {
      for (i = 3; i <= NF; i++) {
        if ($i ~ /^[0-9]+x[0-9]+\+/) { print $i; break }
      }
      exit
    }
  ' <<<"$query")
  if [ "${current%%+*}" = "$mode" ]; then
    if [ "$primary_set" -eq 0 ]; then
      xrandr --output "$output" --primary >/dev/null 2>&1 || true
      primary_set=1
    fi
    continue
  fi

  if [ "$primary_set" -eq 0 ]; then
    xrandr --output "$output" --mode "$mode" --primary >/dev/null 2>&1 || true
    primary_set=1
  else
    xrandr --output "$output" --mode "$mode" >/dev/null 2>&1 || true
  fi
done <<<"$outputs"

# Give RandR time to resize the root window before wallpapers/bars query geometry.
sleep 0.5
