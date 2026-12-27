#!/usr/bin/env bash
set -euo pipefail

# Fast Alt-Tab window switcher for i3 using rofi.
#
# - Single Alt+Tab switches immediately to the next MRU window.
# - The list is never left hanging when Alt is released: an X11 watcher detects
#   key release even if it happened before rofi grabbed the keyboard, and
#   commits rofi's current selection via a synthetic Alt_L release.
# - While Alt is held, Alt+Tab / Alt+Shift+Tab cycle through the list.
# - Esc / Alt+Esc cancels.
#
# Usage: window-switcher.sh [next|prev]
# Bound in i3 to Mod1+Tab / Mod1+Shift+Tab.

if pgrep -x rofi >/dev/null 2>&1; then
  exit 0
fi

exec python3 - "${1:-next}" <<'PY'
import ctypes
import json
import subprocess
import sys
import time

direction = sys.argv[1] if len(sys.argv) > 1 else 'next'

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
    if direction == 'prev':
        ordered = [wids[-1]] + wids[:-1]
    else:
        # Row 0 = next MRU window; row 1 = current window (still selectable).
        ordered = [wids[1], wids[0]] + wids[2:]
else:
    ordered = wids

def focus(wid):
    subprocess.run(['i3-msg', f'[id={hex(wid)}] focus'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# Fast tap: if Alt is not held, or gets released within the short debounce
# window, switch immediately without ever showing rofi (zero lingering menu).
deadline = time.monotonic() + 0.06
while True:
    if not (mod_state() & 8):
        focus(ordered[0])
        sys.exit(0)
    if time.monotonic() >= deadline:
        break
    time.sleep(0.002)

labels = []
import re
for wid in ordered:
    vals = [c for c in prop_str(wid, 'WM_CLASS').split('\0') if c]
    label = vals[1] if len(vals) >= 2 else (vals[0] if vals else 'window')
    title = prop_str(wid, '_NET_WM_NAME') or prop_str(wid, 'WM_NAME')
    display = f'{label}  {title}' if title else label
    labels.append(display.replace('\t', ' ').replace('\n', ' '))

proc = subprocess.Popen(
    ['rofi', '-dmenu', '-no-custom', '-format', 'i',
     '-kb-cancel', 'Alt+Escape,Escape',
     '-kb-accept-entry', '!Alt_L,!Alt_R,!Alt+Alt_L,!Alt+Alt_R,Return,KP_Enter',
     '-kb-row-down', 'Alt+Tab,Down,Control+n',
     '-kb-row-up', 'Alt+Shift+Tab,Up,Control+p',
     '-kb-element-next', '', '-kb-element-prev', '',
     '-theme-str',
     'window { width: 980px; } mainbox { padding: 16px; } listview { lines: 10; scrollbar: false; } element { padding: 10px; }',
     '-p', 'Windows'],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
)
try:
    proc.stdin.write(('\n'.join(labels) + '\n').encode('utf-8'))
    proc.stdin.close()
except BrokenPipeError:
    pass

# Watch for Alt release with minimal latency.
alt_kc = x11.XKeysymToKeycode(d, x11.XStringToKeysym(b'Alt_L'))
while proc.poll() is None:
    if not (mod_state() & 8):
        if not rofi_window_exists():
            # Released before rofi mapped: kill it at once, switch to next window.
            proc.terminate()
            focus(ordered[0])
            sys.exit(0)
        # Rofi is up: trigger its Alt-release accept binding immediately.
        xtst.XTestFakeKeyEvent(d, alt_kc, 0, 0)
        x11.XFlush(d)
        break
    time.sleep(0.002)

try:
    out, _ = proc.communicate(timeout=2)
except subprocess.TimeoutExpired:
    proc.kill()
    out, _ = proc.communicate()

idx_str = out.decode('utf-8', 'replace').strip()
if idx_str.isdigit():
    idx = int(idx_str)
    if 0 <= idx < len(ordered):
        focus(ordered[idx])
PY
