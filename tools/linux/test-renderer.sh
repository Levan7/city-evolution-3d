#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/data" CE_DISPLAY_DRIVER=auto DISPLAY= WAYLAND_DISPLAY=
profile="$XDG_DATA_HOME/godot/app_userdata/City Evolution 3D Alpha"
mkdir -p "$profile"
export TEST_LOG="$tmp/log"
cat > "$tmp/engine" <<'ENGINE'
#!/usr/bin/env bash
set -eu
printf '%s\n' "$*" >> "$TEST_LOG"
exit "${TEST_FAIL:-0}"
ENGINE
chmod +x "$tmp/engine"
prefix='--rendering-method gl_compatibility --rendering-driver opengl3'
check() {
    local expected="$1"; shift
    : > "$TEST_LOG"
    ./launch-godot.sh "$tmp/engine" "$@"
    [[ "$(wc -l < "$TEST_LOG")" == 1 ]]
    grep -Fxq -- "$prefix$expected" "$TEST_LOG"
}
printf '[video]\nrenderer="forward_plus"\n' > "$profile/preferences.cfg"
check ''
check ' --resolution 1280x800' --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x800
check '' --rendering-method=forward_plus --rendering-driver=vulkan
check ' --headless --quit-after 3' --headless --quit-after 3
check ' -- --ce-safe-renderer' -- --ce-safe-renderer
check ' -- --custom-argument' -- --custom-argument
: > "$TEST_LOG"
if TEST_FAIL=7 ./launch-godot.sh "$tmp/engine"; then exit 1; else [[ $? == 7 ]]; fi
[[ "$(wc -l < "$TEST_LOG")" == 1 ]]
echo "PASS OpenGL-only launch, legacy preferences and flags, headless, user arguments and no restart loops"
