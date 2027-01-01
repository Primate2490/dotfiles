#!/usr/bin/env bash
set -euo pipefail

direction="${1:-next}"

python3 - "$direction" <<'PY'
import json
import subprocess
import sys

direction = sys.argv[1] if len(sys.argv) > 1 else "next"

def i3(msg):
    return subprocess.check_output(["i3-msg", "-t", msg])

def leaves(node, out):
    # include floating and tiling containers that are actual windows
    for key in ("floating_nodes", "nodes"):
        for child in node.get(key, []):
            leaves(child, out)
    # a leaf window: has a window id and no child containers
    if node.get("window") is not None and not node.get("nodes") and not node.get("floating_nodes"):
        out.append(node)

tree = json.loads(i3("get_tree"))
wins = []
leaves(tree, wins)

# keep only windows on a visible/focused workspace context? keep all managed windows
# de-dup while preserving order
seen = set()
ordered = []
for w in wins:
    cid = w.get("id")
    if cid in seen:
        continue
    seen.add(cid)
    ordered.append(w)

if len(ordered) < 2:
    # fallback to i3 native cycling
    cmd = "focus prev" if direction == "prev" else "focus next"
    subprocess.run(["i3-msg", "-q", cmd])
    raise SystemExit(0)

focused_idx = None
for i, w in enumerate(ordered):
    if w.get("focused"):
        focused_idx = i
        break

if focused_idx is None:
    # no focused window found; just focus first
    target = ordered[0]
else:
    step = -1 if direction == "prev" else 1
    target = ordered[(focused_idx + step) % len(ordered)]

subprocess.run(["i3-msg", "-q", f"[con_id={target['id']}] focus"])
PY
