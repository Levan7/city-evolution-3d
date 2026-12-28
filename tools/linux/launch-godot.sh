#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Select the renderer BEFORE Godot's window/device is initialized.
set -euo pipefail
engine="$1"
shift
profile="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/City Evolution 3D Alpha"
before=()
after=()
separator=false
explicit_display=false
explicit_renderer=false
headless=false
safe=false
previous=""
for arg in "$@"; do
    if [[ "$separator" == true ]]; then
        after+=("$arg")
        [[ "$arg" != --ce-safe-renderer ]] || safe=true
        continue
    fi
    if [[ "$previous" == --display-driver && "$arg" == headless ]]; then headless=true; fi
    previous="$arg"
    case "$arg" in
        --) separator=true; continue ;;
        --headless|--display-driver=headless) headless=true; explicit_display=true ;;
        --display-driver|--display-driver=*) explicit_display=true ;;
        --rendering-method|--rendering-method=*|--rendering-driver|--rendering-driver=*) explicit_renderer=true ;;
    esac
    before+=("$arg")
done

if [[ "$explicit_display" == false ]]; then
    driver="${CE_DISPLAY_DRIVER:-auto}"
    if [[ "$driver" == auto ]]; then
        socket="${WAYLAND_DISPLAY:-}"
        if [[ -n "$socket" && "$socket" != /* ]]; then
            socket="${XDG_RUNTIME_DIR:-/nonexistent}/$socket"
        fi
        if [[ -n "$socket" && -S "$socket" ]]; then driver=wayland
        elif [[ -n "${DISPLAY:-}" ]]; then driver=x11
        fi
    fi
    case "$driver" in
        wayland|x11) before=(--display-driver "$driver" "${before[@]}") ;;
        auto) ;;
        *) echo "Invalid CE_DISPLAY_DRIVER: $driver (use auto, wayland or x11)" >&2; exit 2 ;;
    esac
fi
# Explicit CLI or headless runs must never unexpectedly relaunch or change settings.
if [[ "$headless" == true || "$explicit_renderer" == true ]]; then
    if [[ "$separator" == true ]]; then exec "$engine" "${before[@]}" -- "${after[@]}"; fi
    exec "$engine" "${before[@]}"
fi
if [[ "$safe" == true ]]; then
    exec "$engine" --rendering-method gl_compatibility --rendering-driver opengl3 "${before[@]}" -- "${after[@]}"
fi
pref=""
if [[ -r "$profile/preferences.cfg" ]]; then
    pref="$(awk '
        /^[[:space:]]*\[/ { section=$0; gsub(/[[:space:]]/,"",section) }
        section=="[video]" && /^[[:space:]]*renderer[[:space:]]*=/ {
            value=$0; sub(/^[^=]*=/,"",value); gsub(/[[:space:]"]/, "",value)
        }
        END {print value}' "$profile/preferences.cfg")"
fi
if [[ "$pref" != forward_plus ]]; then
    if [[ "$separator" == true ]]; then exec "$engine" "${before[@]}" -- "${after[@]}"; fi
    exec "$engine" "${before[@]}"
fi

# Direct Vulkan launch. Keep a tiny readiness receipt so failure BEFORE the
# title can be recovered once; a later crash must not silently start a second game.
token="$$-$(date +%s%N)"
receipt="$profile/renderer-handoff-$token.txt"
if ! mkdir -p "$profile" || ! printf pending > "$receipt"; then
    echo "Cannot prepare Vulkan startup. Using OpenGL." >&2
    exec "$engine" --rendering-method gl_compatibility --rendering-driver opengl3 "${before[@]}" -- "${after[@]}" --ce-safe-renderer
fi
trap 'rm -f "$receipt"' EXIT
status=0
"$engine" --rendering-method forward_plus --rendering-driver vulkan "${before[@]}" -- "${after[@]}" "--ce-renderer-boot=$token" --ce-renderer-target=forward_plus || status=$?
result="$(cat "$receipt" 2>/dev/null || true)"
rm -f "$receipt"
trap - EXIT
if [[ "$status" != 0 && "$result" != ready ]]; then
    echo "Vulkan did not reach the title screen. Recovering with OpenGL." >&2
    exec "$engine" --rendering-method gl_compatibility --rendering-driver opengl3 "${before[@]}" -- "${after[@]}" --ce-safe-renderer
fi
exit "$status"
