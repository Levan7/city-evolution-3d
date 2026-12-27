#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Godot 4.8 includes native Wayland and X11 display drivers.
set -euo pipefail
engine="$1"
shift
for arg in "$@"; do
    case "$arg" in
        --headless|--display-driver|--display-driver=*) exec "$engine" "$@" ;;
    esac
done
driver="${CE_DISPLAY_DRIVER:-auto}"
if [[ "$driver" == auto ]]; then
    socket="${WAYLAND_DISPLAY:-}"
    if [[ -n "$socket" && "$socket" != /* ]]; then
        socket="${XDG_RUNTIME_DIR:-/nonexistent}/$socket"
    fi
    if [[ -n "$socket" && -S "$socket" ]]; then
        driver=wayland
    elif [[ -n "${DISPLAY:-}" ]]; then
        driver=x11
    fi
fi
case "$driver" in
    wayland|x11) exec "$engine" --display-driver "$driver" "$@" ;;
    auto) exec "$engine" "$@" ;;
    *) echo "Invalid CE_DISPLAY_DRIVER: $driver (use auto, wayland or x11)" >&2; exit 2 ;;
esac
