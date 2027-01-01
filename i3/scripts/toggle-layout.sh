#!/usr/bin/env bash
set -euo pipefail

# Toggle active XKB group (US/RU) without XKB grab options (so Super+Shift+Space still works).
# Uses XkbLockGroup via ctypes; falls back to setxkbmap if unavailable.
python3 - <<'PY'
import ctypes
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

# Toggle between group 0 (us) and 1 (ru). If more groups exist, cycle.
# We assume 2 layouts (us,ru) as configured by this rice.
current = state.locked_group
# determine number of groups from layout string is not available here;
# for this rice it's always 2.
target = 0 if current == 1 else 1
lib.XkbLockGroup(d, 0x0100, target)
lib.XFlush(d)
lib.XCloseDisplay(d)
PY
status=$?
if [ "$status" -ne 0 ]; then
  # Fallback: simple single-layout toggle
  layout=$(setxkbmap -query | awk '/layout:/{print $2; exit}')
  case "$layout" in
    *ru*) setxkbmap -layout us ;;
    *)    setxkbmap -layout ru ;;
  esac
fi
