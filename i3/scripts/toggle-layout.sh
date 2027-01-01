#!/usr/bin/env bash
set -euo pipefail

# Cycle active XKB group (US/RU/KR) without XKB grab options (so Super+Shift+Space still works).
# Uses XkbLockGroup via ctypes; falls back to setxkbmap if unavailable.
python3 - <<'PY'
import ctypes
import subprocess
import sys

class XkbStateRec(ctypes.Structure):
    _fields_ = [
        ("group", ctypes.c_ubyte),
        ("locked_group", ctypes.c_ubyte),
        ("base_group", ctypes.c_ushort),
        ("latched_group", ctypes.c_ushort),
        ("mods", ctypes.c_ubyte),
        ("base_mods", ctypes.c_ubyte),
        ("latched_mods", ctypes.c_ubyte),
        ("locked_mods", ctypes.c_ubyte),
        ("compat_state", ctypes.c_ubyte),
        ("grab_mods", ctypes.c_ubyte),
        ("compat_grab_mods", ctypes.c_ubyte),
        ("lookup_mods", ctypes.c_ubyte),
        ("compat_lookup_mods", ctypes.c_ubyte),
        ("ptr_buttons", ctypes.c_ushort),
    ]

try:
    query = subprocess.check_output(["setxkbmap", "-query"], text=True)
except (OSError, subprocess.CalledProcessError):
    query = ""

groups = 2
for line in query.splitlines():
    if line.startswith("layout:"):
        groups = len(line.split(":", 1)[1].strip().split(","))
        break
groups = max(groups, 2)

try:
    lib = ctypes.cdll.LoadLibrary("libX11.so.6")
except OSError:
    raise SystemExit(1)

lib.XOpenDisplay.restype = ctypes.c_void_p
lib.XOpenDisplay.argtypes = [ctypes.c_char_p]
lib.XkbGetState.restype = ctypes.c_int
lib.XkbGetState.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.POINTER(XkbStateRec)]
lib.XkbLockGroup.restype = ctypes.c_int
lib.XkbLockGroup.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_uint]
lib.XFlush.restype = ctypes.c_int
lib.XFlush.argtypes = [ctypes.c_void_p]
lib.XCloseDisplay.restype = ctypes.c_int
lib.XCloseDisplay.argtypes = [ctypes.c_void_p]

d = lib.XOpenDisplay(None)
if not d:
    raise SystemExit(1)

state = XkbStateRec()
# XkbUseCoreKbd = 0x0100
if lib.XkbGetState(d, 0x0100, ctypes.byref(state)) != 0:
    lib.XCloseDisplay(d)
    raise SystemExit(1)

target = (state.locked_group + 1) % groups
lib.XkbLockGroup(d, 0x0100, target)
lib.XFlush(d)
lib.XCloseDisplay(d)
PY
status=$?
if [ "$status" -ne 0 ]; then
  # Fallback: cycle single-layout setxkbmap (us -> ru -> kr -> us)
  state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/rice"
  state_file="$state_dir/layout"
  mkdir -p "$state_dir"
  prev=$(cat "$state_file" 2>/dev/null || printf 'us')
  case "$prev" in
    us) next=ru ;;
    ru) next=kr ;;
    *)  next=us ;;
  esac
  setxkbmap "$next"
  printf '%s\n' "$next" > "$state_file"
fi
