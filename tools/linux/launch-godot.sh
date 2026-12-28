#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Public builds use one supported renderer: OpenGL Compatibility.
set -euo pipefail
engine="$1"
shift
before=()
after=()
separator=false
explicit_display=false
skip_renderer_value=false
for arg in "$@"; do
    if [[ "$separator" == true ]]; then
        after+=("$arg")
        continue
    fi
    if [[ "$skip_renderer_value" == true ]]; then
        skip_renderer_value=false; continue
    fi
    case "$arg" in
        --) separator=true; continue ;;
        --headless|--display-driver=headless) explicit_display=true ;;
        --display-driver|--display-driver=*) explicit_display=true ;;
        --rendering-method|--rendering-driver) skip_renderer_value=true; continue ;;
        --rendering-method=*|--rendering-driver=*) continue ;;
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
# Ignore renderer overrides from older shortcuts. Preserve display, logging,
# headless, and positional/user arguments. Never read the retired preference.
before=(--rendering-method gl_compatibility --rendering-driver opengl3 "${before[@]}")
if [[ "$separator" == true ]]; then exec "$engine" "${before[@]}" -- "${after[@]}"; fi
exec "$engine" "${before[@]}"
