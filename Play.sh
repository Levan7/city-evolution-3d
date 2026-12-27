#!/usr/bin/env bash
set -eu
cd -- "$(dirname -- "$0")"
if [ -x ./Godot ]; then
  engine=./Godot
else
  engine=godot
fi
if ! command -v "$engine" >/dev/null; then
  echo "Godot 4.8 is required. Use the Linux bundle or install Godot."
  exit 1
fi
if ! ldd game/bin/city_bridge.so > dependencies.log 2>&1 || grep -q 'not found' dependencies.log; then
  cat dependencies.log
  echo "Missing native dependencies. See README.md."
  exit 1
fi
if [ ! -f game/.godot/extension_list.cfg ] || [ ! -e game/.godot/.ce-imported ]; then
  echo "Importing City Evolution 3D assets for the first launch..."
  "$engine" --headless --path game --import >import.log 2>&1 || { tail -40 import.log; exit 1; }
  if grep -Eq 'SCRIPT ERROR|ERROR:' import.log; then
    grep -E 'ERROR:' import.log | head -20
    exit 1
  fi
  touch game/.godot/.ce-imported
fi
exec bash tools/linux/launch-godot.sh "$engine" --path game "$@"
