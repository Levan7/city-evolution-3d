#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
if [[ $# != 2 ]]; then
    echo "Usage: $0 <Linux export directory> <new AppDir>" >&2
    exit 2
fi
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
export_dir="$(realpath "$1")"
appdir="$(realpath -m "$2")"
if [[ -e "$appdir" ]]; then
    echo "AppDir already exists: $appdir" >&2
    exit 1
fi
mkdir -p "$appdir/usr/bin/bin" "$appdir/usr/share/doc/city-evolution-3d"
# Godot loads the PCK and external GDExtension relative to its executable.
install -m 755 "$export_dir/CityEvolution3D.x86_64" "$appdir/usr/bin/CityEvolution3D.x86_64"
install -m 644 "$export_dir/CityEvolution3D.pck" "$appdir/usr/bin/CityEvolution3D.pck"
install -m 755 "$root/game/bin/city_bridge.so" "$appdir/usr/bin/bin/city_bridge.so"
# Godot desktop export may place the extension next to the executable.
ln -s bin/city_bridge.so "$appdir/usr/bin/city_bridge.so"
install -m 644 "$root/game/assets/io.github.lincity_ng.lincity-ng_2x.png" "$appdir/city-evolution-3d.png"
ln -s city-evolution-3d.png "$appdir/.DirIcon"
cp "$root/README.md" "$root/COPYING.txt" "$root/COPYING-data.txt" "$appdir/usr/share/doc/city-evolution-3d/"
cp -a "$root/licenses" "$appdir/usr/share/doc/city-evolution-3d/"
cat > "$appdir/city-evolution-3d.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=City Evolution 3D
Comment=City-building simulation
Exec=CityEvolution3D.x86_64
Icon=city-evolution-3d
Terminal=false
Categories=Game;Simulation;
DESKTOP
install -m 755 "$root/tools/linux/launch-godot.sh" "$appdir/usr/bin/launch-godot.sh"
cat > "$appdir/AppRun" <<'RUN'
#!/usr/bin/env bash
set -euo pipefail
appdir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$appdir/usr/bin"
exec "$appdir/usr/bin/launch-godot.sh" "$appdir/usr/bin/CityEvolution3D.x86_64" "$@"
RUN
chmod +x "$appdir/AppRun"
