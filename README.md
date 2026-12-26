# City Evolution 3D • Godot Alpha 5

Separate desktop port based on the most recent available Preview 38 Hotfix 3 working-tree snapshot (the validation work based on commit 1e39151). The native simulation was refreshed from that snapshot, with only the display adapter change in resources.hpp. This retains the original economic rules, build restrictions, technology thresholds, map sizes and saves. The remote repository could not be independently refreshed, so code newer than this snapshot is not verified.

## Alpha 5

- Desktop-style tabbed civic windows, native Budget / public services controls and transport fares, including airports.
- Road and other linear tool previews before release; Ctrl swaps the L-shaped route direction, Escape cancels.
- Right drag pans, Z + click zooms in, Shift + Z + click zooms out, and screen edges scroll.
- Title and UI click effects, animated water, denser weather particles, retuned sunlight and shadow cascades, and operating-state effects for selected buildings.
- CI executes a civic regression test and retains Linux build logs. The exact prior Linux failure still needs the Actions log.

## Alpha 4 (previous)

- New world, load, save, settings and credits use controls imported from the desktop XML, with original imagery and font. The menu reference comes from the available 38.2 desktop data. Select a landscape or a ready-made city directly. Continue starts a village if there is nothing to resume. Save becomes available once a city is open.
- Menu / Save city returns to the title screen. Six named slots, autosave loading and Browse files are available. Esc retains a quick access menu for 3D and simulation controls.
- Select a building to see its native report in the lower right. Repeat the selection or use the arrows to switch pages. The map now has ten view modes. Overlay colors are approximations. Market and port trade use checkbox columns.
- Forestry communes now have three cabin variants, log stacks, timber frames, conifers, a charcoal kiln and an animated worker. Farms have fenced rows and sheds. Roads, grass, water, foliage and roofs use distinct color and snow handling.
- V opens an optional comparison using the original sprite assets in the current city. V again restores the 3D view. Orbit, free flight and wider zoom return to 3D. The comparison uses simplified weather and effects. Use the default 3D view for district overlays and surveys.

## Other port features

- Original-source grass, slate, brick, roof, cobble and wood derived textures on actual 3D geometry. Early housing parcels have smaller dwellings, gardens and allotments, and later housing has detailed masonry and windows. Roads, civic services and vegetation have revised silhouettes and colours.
- Native traffic assets are no longer all shown as cars: horses, pedestrians, carriages, carts, pump wagons, buses, trucks, trains and boats have separate 3D shapes. Early technology uses the native horse-era rule. Moving road actors reserve their next segment and wait on congestion. External transit/emergency actors use a proximity overlap guard.
- Horse and pedestrian motion, windmill/turbine rotation, venue movement, smoke, fire, holiday effects and snow. The New Year show follows the simulation calendar.
- Property/redevelopment panel, district policies, per-market labour/food/coal buy and sell controls, City Times and goal/achievement information have been added to the Godot UI. The market controls write to the native simulation.
- Original icon and title assets; HUD uses the original 128×64 isometric tile scale in the starting orthographic camera. Free Camera3D flight remains available.

This is a **parity development alpha**, not a complete replacement for the 2D build.

## Play on Linux x86-64

The source tree excludes generated binaries and editor caches. Build the native module first using the CMake commands below. Install Godot 4.8, then use `bash Play.sh`. Choose New world → Good Times → Open city for a populated city or choose a landscape and Create World for a fresh start.

## Windows and GitHub

The portable Windows package opens with CityEvolution3D.exe after full extraction. Run-With-Log.bat records startup and title clicks in launch.log. The separate Git bundle can be cloned locally with `git clone CityEvolution-3D-Alpha4.bundle city-evolution-3d`. Keep the Godot and native folders at the repository root. The repository is local and does not contain GitHub credentials, remotes or release binaries.

The workflow in `.github/workflows/godot-windows.yml` builds on pushes to main, pull requests and manual dispatch. It uses a compiler cache, imports the project, runs the headless suites, exports with matching Godot 4.8 templates and smoke-tests the Windows executable. Download the artifact from the completed run. The workflow has not yet run on a GitHub runner. GPU rendering still needs separate verification.

## Camera and controls

| Action | Control |
|---|---|
| Orbit and tilt | Middle mouse drag |
| Pan | WASD, arrows, right drag, Shift + middle drag or screen edge |
| Rotate | Q / E |
| Zoom | Mouse wheel |
| Toggle orthographic and perspective | O |
| Original sprite comparison | V |
| Enter free flight | F |
| Look and move in flight | Mouse and WASD, Q down, E up, Shift for extra speed |
| Return to building | F or Escape |
| Reset map view | Home |
| Build or inspect | Left click with the selected tool |
| Inspect | Left click with Query tool |
| Laptop zoom | Z + left click / Shift + Z + left click |
| Route preview | Drag left; Ctrl switches bend, release commits, Escape cancels |
| Hide tall buildings | H |
| Pause, quick save, quick load | Space, F5, F9 |

Flight captures the pointer and disables construction while exploring. Flight can pass through buildings. Quick saves and preferences use the separate City Evolution 3D Alpha data directory. Use copies of desktop saves for tests. Opening and saving use the native gzip XML format.

## Scope and known limitations

The integration uses the native simulation and its building catalogue, district policies, advisor reports, power and transit calculations, mayor, budgets, weather, time and save code. The title, construction drawers, speed panel and minimap controls use original artwork from the prior port. Some dialogs and report pages still differ from the 2D game, and not every source sprite is represented by a faithful, unique model. Exact animations, special events, seasonal characters, aircraft, elevated transit, emergency presentation and landmark models are not complete. Reservations and proximity checks reduce overlap but are not a complete traffic physics system; visual stress testing is still needed. Terrain is flat, and distant chunks may appear or disappear when flying. Test reports do not establish perfect day-by-day parity or bidirectional desktop-save round trips.

The supplied model review is **an offline Blender render of actual Godot mesh geometry**, arranged in a sample city. Lighting and texture sampling differ from the game's renderer. It is not a live screenshot. The separate Windows Alpha 4 release now contains a freshly compiled Windows DLL; the original 38.2 DLL remains excluded. Windows colour, real GPU rendering, visual traffic behaviour, frame rate and interactive audio were not verified in this environment.

## Rebuild the GDExtension

Use CMake 3.24+, Ninja and a C++17 compiler. The CMake configuration downloads libxml2 and, on Windows, zlib. Linux needs zlib development headers. Godot's generated C extension interface is included in native/. There is no SDL3 or godot-cpp build dependency. The Linux test module was compiled directly with GCC and linked to the system libxml2 and zlib. The Windows DLL was also cross-compiled using a recovered LLVM-MinGW 20250613 UCRT toolchain, reusing only C dependency DLLs from a previous Windows distribution. See tools/windows-cross/README.md for details. Windows runtime testing remains outstanding.

```sh
cmake -S native -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build --target city_bridge --parallel 4
```

On Windows use MinGW-w64 UCRT64. Build game/bin/city_bridge.dll before importing the project. 

## Tests

From the project root, after import, run the following using your installed Godot 4.8 executable. The tests create temporary cities in the project's user data directory.

```sh
godot --headless --path game --import
godot --headless --path game -s click_check.gd
godot --headless --path game -s parity_test.gd
godot --headless --path game -s hud_test.gd
godot --headless --path game -s integration.gd
godot --headless --path game -s scenarios_test.gd
```

All five Linux headless suites passed, including seven scenarios and all six map sizes (50–400), HUD checks at three screen resolutions, construction, camera movement, save/reload, market control, property, City Times, goals, early-era traffic and changing animated meshes, and the holiday clock. See TEST-RESULTS.txt. A graphical desktop was unavailable for interactive testing, shader verification, audio playback and frame-rate checks.

## Credits and licensing

- City Evolution by Levan7 and contributors, based on LinCity-NG and the original LinCity by I J Peters and Greg Sharp.
- This project uses City Evolution’s C++ simulation. Component-level attribution is retained in the corresponding source files.
- The native engine retains its GPL-2.0-or-later license and author notices. See `COPYING.txt`, `COPYING-data.txt`, and `licenses/` for code, asset and dependency terms. Music includes tracks by pronobozo and Robert van Herk.

## Linux AppImage workflow

The Linux AppImage workflow runs independently of Windows on pushes to main,
pull requests and manual dispatch. It builds the simulation on Ubuntu 24.04,
runs the five headless test suites, exports Godot's Linux release, packages an
x86-64 AppImage, and smoke-tests the packaged title screen before uploading.
The AppImage includes the native module, Godot executable and assets; it does
not include an editor or compiler. It targets recent Linux x86-64 systems.

Download the Linux AppImage artifact from a successful Actions run, extract the
artifact ZIP, and launch the AppImage:

```sh
chmod +x CityEvolution-38.3-Godot3D-Alpha5-Linux-x86_64.AppImage
./CityEvolution-38.3-Godot3D-Alpha5-Linux-x86_64.AppImage
```

If FUSE mounting is unavailable, add `--appimage-extract-and-run`. The workflow
tests headless startup, which does not establish GPU rendering parity.
