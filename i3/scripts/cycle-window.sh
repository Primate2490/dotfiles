#!/usr/bin/env bash
set -euo pipefail

direction="${1:-next}"

exec python3 - "$direction" <<'PY'
import json
import subprocess
import sys

direction = sys.argv[1] if len(sys.argv) > 1 else "next"

def i3(msg):
    return subprocess.check_output(["i3-msg", "-t", msg], text=True)

def leaves(node, out):
    ntype = node.get("type", "")
    # skip dock/desktop containers (polybar, etc.)
    if ntype in ("dockarea",):
        return
    for key in ("nodes", "floating_nodes"):
        for child in node.get(key, []):
            leaves(child, out)
    wid = node.get("window")
    if wid is None:
        return
    if node.get("nodes") or node.get("floating_nodes"):
        return
    # skip docks/desktops
    wtype = node.get("window_type") or ""
    if wtype in ("dock", "desktop"):
        return
    props = node.get("window_properties") or {}
    if (props.get("class") or "").lower() == "polybar":
        return
    out.append(node)

tree = json.loads(i3("get_tree"))
wins = []
leaves(tree, wins)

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
    raise SystemExit(0)

focused_idx = None
for i, w in enumerate(ordered):
    if w.get("focused"):
        focused_idx = i
        break

if focused_idx is None:
    # no managed window focused (e.g. desktop focus) - focus first/last
    target = ordered[0] if direction != "prev" else ordered[-1]
else:
    step = -1 if direction == "prev" else 1
    target = ordered[(focused_idx + step) % len(ordered)]

subprocess.run(["i3-msg", "-q", f"[con_id={target['id']}] focus"], check=False)
PY
