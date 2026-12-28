#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/data" CE_DISPLAY_DRIVER=auto DISPLAY= WAYLAND_DISPLAY=
profile="$XDG_DATA_HOME/godot/app_userdata/City Evolution 3D Alpha"
mkdir -p "$profile"
export TEST_LOG="$tmp/log" TEST_PROFILE="$profile"
cat > "$tmp/engine" <<'ENGINE'
#!/usr/bin/env bash
set -eu
printf '%s\n' "$*" >> "$TEST_LOG"
for arg in "$@"; do
    case "$arg" in
        --ce-renderer-boot=*)
            if [[ "${TEST_FAIL:-0}" == 1 ]]; then exit 9; fi
            printf ready > "$TEST_PROFILE/renderer-handoff-${arg#*=}.txt"
            if [[ "${TEST_LATE_FAIL:-0}" == 1 ]]; then exit 7; fi
            ;;
    esac
done
ENGINE
chmod +x "$tmp/engine"
printf '[video]\nrenderer_backend="mobile"\n' > "$profile/preferences.cfg"
./launch-godot.sh "$tmp/engine"
[[ "$(wc -l < "$TEST_LOG")" == 1 ]]
grep -q '^--rendering-method mobile --rendering-driver vulkan -- --ce-renderer-boot=' "$TEST_LOG"
echo "PASS saved Vulkan starts once, directly (no preceding OpenGL launch)"
: > "$TEST_LOG"
TEST_FAIL=1 ./launch-godot.sh "$tmp/engine"
[[ "$(wc -l < "$TEST_LOG")" == 2 ]]
grep -q '^--rendering-method gl_compatibility --rendering-driver opengl3 -- --ce-safe-renderer' "$TEST_LOG"
echo "PASS startup failure falls back to OpenGL exactly once"
: > "$TEST_LOG"
if TEST_LATE_FAIL=1 ./launch-godot.sh "$tmp/engine"; then exit 1; fi
[[ "$(wc -l < "$TEST_LOG")" == 1 ]]
echo "PASS no unwanted relaunch after reaching title"
: > "$TEST_LOG"
./launch-godot.sh "$tmp/engine" --rendering-method gl_compatibility -- --ce-renderer-handoff=12-34 --ce-renderer-target=gl_compatibility
[[ "$(wc -l < "$TEST_LOG")" == 1 ]]
grep -q '^--rendering-method gl_compatibility -- --ce-renderer-handoff=12-34' "$TEST_LOG"
: > "$TEST_LOG"
./launch-godot.sh "$tmp/engine" --headless --quit-after 3
grep -qx -- '--headless --quit-after 3' "$TEST_LOG"
: > "$TEST_LOG"
./launch-godot.sh "$tmp/engine" -- --ce-safe-renderer
grep -qx -- '--rendering-method gl_compatibility --rendering-driver opengl3 -- --ce-safe-renderer' "$TEST_LOG"
: > "$TEST_LOG"
printf '[video]\nrenderer_backend="gl_compatibility"\n[audio]\nrenderer_backend="mobile"\n' > "$profile/preferences.cfg"
./launch-godot.sh "$tmp/engine"
[[ "$(wc -l < "$TEST_LOG")" == 1 && -z "$(cat "$TEST_LOG")" ]]
echo "PASS explicit restart, headless, recovery and GL preference"
: > "$TEST_LOG"
printf '[video]\nrenderer="forward_plus"\n' > "$profile/preferences.cfg"
./launch-godot.sh "$tmp/engine"
[[ "$(wc -l < "$TEST_LOG")" == 1 && -z "$(cat "$TEST_LOG")" ]]
echo "PASS retired Forward+ choice never silently re-enables Vulkan"
