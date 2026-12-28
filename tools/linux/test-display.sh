#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
tmp="$(mktemp -d)"
export XDG_DATA_HOME="$tmp/data"
trap 'rm -rf "$tmp"' EXIT
check() {
    local expected="$1"; shift
    result="$("$@")"
    [[ "$result" == "$expected" ]] || { echo "Expected $expected, got $result" >&2; exit 1; }
}
check '--rendering-method gl_compatibility --rendering-driver opengl3 --display-driver x11' env CE_DISPLAY_DRIVER=x11 ./launch-godot.sh echo
check '--rendering-method gl_compatibility --rendering-driver opengl3 --headless --quit-after 5' env CE_DISPLAY_DRIVER=wayland ./launch-godot.sh echo --headless --quit-after 5
check '--rendering-method gl_compatibility --rendering-driver opengl3 --display-driver x11' env CE_DISPLAY_DRIVER=wayland ./launch-godot.sh echo --display-driver x11
check '--rendering-method gl_compatibility --rendering-driver opengl3 --display-driver x11' env CE_DISPLAY_DRIVER=auto WAYLAND_DISPLAY=not-a-socket XDG_RUNTIME_DIR="$tmp" DISPLAY=:0 ./launch-godot.sh echo
python3 - "$tmp" <<'PY'
import socket, sys, subprocess, os
d=sys.argv[1]
try:
    s=socket.socket(socket.AF_UNIX)
except PermissionError:
    if os.environ.get("CI"): raise
    print("SKIP live Wayland socket fixture: local sandbox blocks Unix sockets")
    sys.exit(0)
s.bind(d+'/wayland-0')
s.listen()
out=subprocess.check_output(['./launch-godot.sh','echo'],env=dict(os.environ,CE_DISPLAY_DRIVER='auto',XDG_RUNTIME_DIR=d,WAYLAND_DISPLAY='wayland-0',DISPLAY=':0'),text=True)
assert out.strip()=='--rendering-method gl_compatibility --rendering-driver opengl3 --display-driver wayland',out
print("PASS native Wayland socket selection")
PY
echo "PASS X11 fallback, explicit driver and headless overrides"
