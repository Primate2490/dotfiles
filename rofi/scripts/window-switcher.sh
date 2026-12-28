#!/usr/bin/env bash
set -euo pipefail

# Fast Alt-Tab window switcher for i3 using rofi.
#
# - Single Alt+Tab switches immediately to the next MRU window.
# - The list is never left hanging when Alt is released: an X11 watcher detects
#   key release even if it happened before rofi grabbed the keyboard, and it
#   commits rofi's current selection via a synthetic Alt_L release.
# - While Alt is held, Alt+Tab / Alt+Shift+Tab cycle through the list.
# - Esc / Alt+Esc cancels.
# - The switcher shows a vertical stack of app icon blocks, with the selected
#   window title below the blocks.
#
# Usage: window-switcher.sh [next|prev]
# Bound in i3 to Mod1+Tab / Mod1+Shift+Tab.

# Internal mode: invoked by rofi's script mode for every UI update.
if [ "${1:-}" = "--rofi-script" ]; then
  exec python3 - "$@" <<'PY'
import json
import os
import subprocess
import sys

state_path = os.environ.get("RICE_ALT_TAB_STATE")
retv = int(os.environ.get("ROFI_RETV", "0"))

if not state_path:
    sys.exit(0)
try:
    with open(state_path, encoding="utf-8") as f:
        state = json.load(f)
except (OSError, ValueError):
    sys.exit(0)

windows = state.get("windows") or []
if not windows:
    sys.exit(0)

# Must match the listview `lines` value in the theme below.
MAX_VISIBLE = 8

idx = int(state.get("index", 0)) % len(windows)

def save_state():
    tmp = f"{state_path}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(state, f)
    os.replace(tmp, state_path)

def focus(wid):
    if wid is None:
        return
    try:
        wid_int = int(wid)
    except (TypeError, ValueError):
        return
    try:
        subprocess.run(["i3-msg", f"[id={hex(wid_int)}] focus"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass

if retv == 10:  # Alt+Tab / Down / Ctrl+n
    idx = (idx + 1) % len(windows)
    state["index"] = idx
    save_state()
elif retv == 11:  # Alt+Shift+Tab / Up / Ctrl+p
    idx = (idx - 1) % len(windows)
    state["index"] = idx
    save_state()
elif retv in (12, 13):  # Return/KP_Enter or Alt release: commit tracked selection
    focus(windows[idx].get("wid"))
    sys.exit(0)
elif retv == 1:  # Mouse accept: commit the clicked row
    clicked = None
    info = os.environ.get("ROFI_INFO", "")
    try:
        info_wid = int(info)
    except (TypeError, ValueError):
        info_wid = None
    if info_wid is not None:
        for win in windows:
            if win.get("wid") == info_wid:
                clicked = win
                break
    if clicked is None:
        clicked = windows[idx]
    focus(clicked.get("wid"))
    sys.exit(0)
elif retv != 0:
    sys.exit(0)

def clean(text, fallback=""):
    text = " ".join(str(text or "").split())
    return text or fallback

def markup_escape(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")

selected = windows[idx]
title = clean(selected.get("title")) or clean(selected.get("label"), "window")

# Keep the active block inside the visible slice when there are more windows
# than listview rows. Rofi always keeps its cursor at row 0 after RESET_DIALOG,
# so the active header is what marks the highlighted block.
if len(windows) > MAX_VISIBLE:
    start = max(0, min(idx - MAX_VISIBLE // 2, len(windows) - MAX_VISIBLE))
    visible = windows[start:start + MAX_VISIBLE]
    active_row = idx - start
else:
    visible = windows
    active_row = idx

out = sys.stdout.buffer

def header(key, value):
    out.write(b"\x00" + key.encode("utf-8") + b"\x1f" +
              str(value).encode("utf-8") + b"\n")

header("prompt", "Windows")
header("message", markup_escape(title))
header("use-hot-keys", "true")
header("no-custom", "true")
header("active", str(active_row))

for win in visible:
    label = clean(win.get("label"), "window")
    text = clean(win.get("title")) or label
    # Row text stays hidden via theme; icon is what is shown in each block.
    out.write(f"{label}  {text}".encode("utf-8"))
    extras = []
    icon = clean(win.get("icon"))
    if icon:
        extras.append(f"icon\x1f{icon}")
    wid = win.get("wid")
    if wid is not None:
        extras.append(f"info\x1f{wid}")
    if extras:
        out.write(b"\x00" + "\x1f".join(extras).encode("utf-8"))
    out.write(b"\n")
PY
fi

if pgrep -x rofi >/dev/null 2>&1; then
  exit 0
fi

self_path="$(readlink -f -- "${BASH_SOURCE[0]}")"
exec python3 - "$self_path" "${1:-next}" <<'PY'
import ctypes
import json
import os
import shlex
import subprocess
import sys
import tempfile
import time

script_path = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else __file__
direction = sys.argv[2] if len(sys.argv) > 2 else 'next'

x11 = ctypes.CDLL('libX11.so.6')
xtst = ctypes.CDLL('libXtst.so.6')

x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
x11.XDefaultRootWindow.restype = ctypes.c_ulong
x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
x11.XInternAtom.restype = ctypes.c_ulong
x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
x11.XGetWindowProperty.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong, ctypes.c_ulong, ctypes.c_long,
    ctypes.c_long, ctypes.c_int, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ubyte)),
]
x11.XGetWindowProperty.restype = ctypes.c_int
x11.XFree.argtypes = [ctypes.c_void_p]
x11.XQueryPointer.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ctypes.POINTER(ctypes.c_uint),
]
x11.XQueryPointer.restype = ctypes.c_int
x11.XQueryTree.argtypes = [
    ctypes.c_void_p, ctypes.c_ulong,
    ctypes.POINTER(ctypes.c_ulong), ctypes.POINTER(ctypes.c_ulong),
    ctypes.POINTER(ctypes.POINTER(ctypes.c_ulong)), ctypes.POINTER(ctypes.c_uint),
]
x11.XQueryTree.restype = ctypes.c_int
x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
x11.XKeysymToKeycode.restype = ctypes.c_uint
x11.XFlush.argtypes = [ctypes.c_void_p]
xtst.XTestFakeKeyEvent.argtypes = [
    ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong,
]
xtst.XTestFakeKeyEvent.restype = ctypes.c_int

d = x11.XOpenDisplay(None)
if not d:
    sys.exit(0)
root = x11.XDefaultRootWindow(d)
atoms = {}

def atom(name):
    if name not in atoms:
        atoms[name] = x11.XInternAtom(d, name.encode(), 0)
    return atoms[name]

def prop_bytes(wid, name):
    actual = ctypes.c_ulong()
    fmt = ctypes.c_int()
    nitems = ctypes.c_ulong()
    rem = ctypes.c_ulong()
    data = ctypes.POINTER(ctypes.c_ubyte)()
    rc = x11.XGetWindowProperty(d, wid, atom(name), 0, 4096, 0, 0,
                                ctypes.byref(actual), ctypes.byref(fmt),
                                ctypes.byref(nitems), ctypes.byref(rem),
                                ctypes.byref(data))
    if rc != 0 or not data:
        return b'', 0
    item_size = ctypes.sizeof(ctypes.c_ulong) if fmt.value == 32 else (fmt.value // 8 or 1)
    raw = bytes(data[:nitems.value * item_size])
    x11.XFree(data)
    return raw, fmt.value

def prop_str(wid, name):
    raw, _ = prop_bytes(wid, name)
    return raw.decode('utf-8', 'replace').rstrip('\0').strip()

def prop_xids(wid, name):
    raw, fmt = prop_bytes(wid, name)
    if fmt == 32 and len(raw) >= ctypes.sizeof(ctypes.c_ulong):
        arr = (ctypes.c_ulong * (len(raw) // ctypes.sizeof(ctypes.c_ulong))).from_buffer_copy(raw)
        return [int(v) for v in arr]
    return [int(x, 16) for x in __import__('re').findall(r'0x[0-9a-fA-F]+', raw.decode('utf-8', 'replace'))]

def mod_state():
    rr, cr = ctypes.c_ulong(), ctypes.c_ulong()
    rx, ry, wx, wy = ctypes.c_int(), ctypes.c_int(), ctypes.c_int(), ctypes.c_int()
    mask = ctypes.c_uint()
    x11.XQueryPointer(d, root, ctypes.byref(rr), ctypes.byref(cr),
                      ctypes.byref(rx), ctypes.byref(ry),
                      ctypes.byref(wx), ctypes.byref(wy), ctypes.byref(mask))
    return mask.value

def rofi_window_exists():
    rr, parent = ctypes.c_ulong(), ctypes.c_ulong()
    children = ctypes.POINTER(ctypes.c_ulong)()
    n = ctypes.c_uint()
    if not x11.XQueryTree(d, root, ctypes.byref(rr), ctypes.byref(parent),
                          ctypes.byref(children), ctypes.byref(n)):
        return False
    for i in range(n.value):
        if 'rofi' in prop_str(children[i], 'WM_CLASS').lower():
            return True
    return False

clients = prop_xids(root, '_NET_CLIENT_LIST')
if not clients:
    sys.exit(0)
active = prop_xids(root, '_NET_ACTIVE_WINDOW')

try:
    tree = json.loads(subprocess.check_output(['i3-msg', '-t', 'get_tree']))
except Exception:
    tree = None

def walk(node):
    if node.get('window'):
        return [node['window']]
    kids = node.get('nodes', []) + node.get('floating_nodes', [])
    by_id = {k['id']: k for k in kids}
    ordered = [by_id[i] for i in node.get('focus', []) if i in by_id]
    ordered += [k for k in kids if k['id'] not in by_id]
    out = []
    for k in ordered:
        out.extend(walk(k))
    return out

mru = walk(tree) if tree else []
client_set = set(clients)
wids = [w for w in mru if w in client_set]
if active and active[0] in client_set:
    cur = active[0]
    if cur in wids:
        wids.remove(cur)
    wids.insert(0, cur)
wids += [w for w in clients if w not in wids]

if len(wids) > 1:
    # MRU candidates first, current window last. Cycling wraps through all
    # windows, including the current one, without skipping or duplicating rows.
    ordered = wids[1:] + [wids[0]]
    start_idx = len(ordered) - 2 if direction == 'prev' else 0
else:
    ordered = wids
    start_idx = 0

def focus(wid):
    try:
        subprocess.run(['i3-msg', f'[id={hex(wid)}] focus'],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass

# Fast tap: if Alt is not held, or gets released within the short debounce
# window, switch immediately without ever showing rofi (zero lingering menu).
deadline = time.monotonic() + 0.06
while True:
    if not (mod_state() & 8):
        focus(ordered[start_idx])
        sys.exit(0)
    if time.monotonic() >= deadline:
        break
    time.sleep(0.002)

def clean_text(value, fallback=''):
    text = ' '.join(str(value or '').split())
    return text or fallback

def desktop_icon_map():
    home = os.path.expanduser('~')
    dirs = [
        os.path.join(home, '.local/share/applications'),
        '/usr/local/share/applications',
        '/usr/share/applications',
        '/var/lib/flatpak/exports/share/applications',
        os.path.join(home, '.local/share/flatpak/exports/share/applications'),
    ]
    best = {}

    def add(key, priority, icon):
        key = clean_text(key).lower()
        if not key or not icon:
            return
        if key not in best or priority < best[key][0]:
            best[key] = (priority, icon)

    for directory in dirs:
        try:
            names = sorted(os.listdir(directory))
        except OSError:
            continue
        for name in names:
            if not name.endswith('.desktop'):
                continue
            fields = {}
            try:
                with open(os.path.join(directory, name), encoding='utf-8',
                          errors='replace') as f:
                    in_entry = False
                    for line in f:
                        line = line.rstrip('\n')
                        if line.startswith('['):
                            in_entry = line.strip() == '[Desktop Entry]'
                            continue
                        if not in_entry or '=' not in line:
                            continue
                        key, value = line.split('=', 1)
                        fields[key.strip()] = value.strip()
            except OSError:
                continue
            if fields.get('Type', 'Application') != 'Application':
                continue
            icon = fields.get('Icon', '')
            if not icon:
                continue
            if icon.startswith('~'):
                icon = os.path.expanduser(icon)
            add(fields.get('StartupWMClass', ''), 0, icon)
            add(name[:-len('.desktop')], 1, icon)
            exec_cmd = fields.get('Exec', '')
            if exec_cmd:
                first = exec_cmd.split()[0].strip('"\'')
                add(os.path.basename(first), 2, icon)
    return best

def window_icon(vals, cls, icon_map):
    for value in [cls] + vals:
        key = clean_text(value).lower()
        if key and key in icon_map:
            return icon_map[key][1]
    return cls or 'application-x-executable'

icon_map = desktop_icon_map()
windows = []
for wid in ordered:
    vals = [c for c in prop_str(wid, 'WM_CLASS').split('\0') if c]
    cls = vals[1] if len(vals) >= 2 else (vals[0] if vals else 'window')
    title = prop_str(wid, '_NET_WM_NAME') or prop_str(wid, 'WM_NAME')
    windows.append({
        'wid': int(wid),
        'label': clean_text(cls, 'window'),
        'title': clean_text(title),
        'icon': window_icon(vals, cls, icon_map),
    })

fd, state_path = tempfile.mkstemp(prefix='rice-alt-tab-', suffix='.json')
with os.fdopen(fd, 'w', encoding='utf-8') as f:
    json.dump({'index': start_idx, 'windows': windows}, f)

env = os.environ.copy()
env['RICE_ALT_TAB_STATE'] = state_path

theme_str = '''
window {
    width: 180px;
    padding: 10px;
    border: 2px;
    border-color: @accent;
    border-radius: 16px;
    background-color: @bg;
}
mainbox {
    children: [ inputbar, listview, message ];
    padding: 4px;
    spacing: 10px;
}
inputbar { enabled: false; }
listview {
    layout: vertical;
    columns: 1;
    lines: 8;
    fixed-height: false;
    spacing: 8px;
    scrollbar: false;
    cycle: true;
    padding: 0px;
}
element {
    orientation: vertical;
    padding: 12px 16px;
    spacing: 0px;
    border: 2px;
    border-color: transparent;
    border-radius: 12px;
    background-color: transparent;
}
element normal.normal,
element alternate.normal,
element selected.normal {
    background-color: transparent;
    border-color: transparent;
}
element normal.active,
element alternate.active,
element selected.active {
    background-color: @bg-alt;
    border-color: @accent;
}
element-icon {
    size: 2.6em;
    horizontal-align: 0.5;
    vertical-align: 0.5;
}
element-text { enabled: false; }
textbox {
    text-color: @fg;
    horizontal-align: 0.5;
}
message {
    padding: 4px 2px 0px 2px;
    margin: 0px;
    border-radius: 0px;
    background-color: transparent;
}
'''

try:
    proc = subprocess.Popen(
        ['rofi', '-show', 'window-switcher',
         '-modi', f'window-switcher:{shlex.quote(script_path)} --rofi-script',
         '-show-icons',
         '-no-custom',
         '-kb-cancel', 'Alt+Escape,Escape',
         '-kb-accept-entry', '',
         '-kb-custom-1', 'Alt+Tab,Down,Control+n',
         '-kb-custom-2', 'Alt+Shift+Tab,Up,Control+p',
         '-kb-custom-3', 'Return,KP_Enter',
         '-kb-custom-4', '!Alt_L,!Alt_R,!Alt+Alt_L,!Alt+Alt_R',
         '-kb-row-down', '', '-kb-row-up', '',
         '-kb-element-next', '', '-kb-element-prev', '',
         '-theme-str', theme_str],
        env=env,
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )

    # Watch for Alt release with minimal latency.
    alt_kc = x11.XKeysymToKeycode(d, x11.XStringToKeysym(b'Alt_L'))
    while proc.poll() is None:
        if not (mod_state() & 8):
            if not rofi_window_exists():
                # Released before rofi mapped: kill it at once, switch to next window.
                proc.terminate()
                try:
                    proc.wait(timeout=1)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()
                focus(ordered[start_idx])
                sys.exit(0)
            # Rofi is up: trigger its Alt-release accept binding immediately.
            xtst.XTestFakeKeyEvent(d, alt_kc, 0, 0)
            x11.XFlush(d)
            break
        time.sleep(0.002)

    try:
        proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()
finally:
    try:
        os.unlink(state_path)
    except OSError:
        pass
PY
