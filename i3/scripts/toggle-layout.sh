#!/usr/bin/env bash
set -euo pipefail

# Cycle IBus input engines (English / Russian / Korean) on Super+Space.
# IBus sets the matching XKB layout automatically; Polybar's internal/xkeyboard
# module follows along via X events.
engines=(xkb:us::eng xkb:ru::rus hangul)

current=$(ibus engine 2>/dev/null || true)
idx=0
for i in "${!engines[@]}"; do
  if [ "${engines[$i]}" = "$current" ]; then
    idx=$i
    break
  fi
done

next=${engines[$(((idx + 1) % ${#engines[@]}))]}
ibus engine "$next"
