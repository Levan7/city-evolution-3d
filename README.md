# City Evolution 3D • Godot Alpha 7

Separate desktop port based on the most recent available Preview 38 Hotfix 3 working-tree snapshot (the validation work based on commit 1e39151). The native simulation was refreshed from that snapshot, with only the display adapter change in resources.hpp. This retains the original economic rules, build restrictions, technology thresholds, map sizes and saves. The remote repository could not be independently refreshed, so code newer than this snapshot is not verified.

[Support City Evolution on Ko-fi](https://ko-fi.com/levan4kgaming)

## Alpha 7 — advisors, construction, atmosphere and settings

- Original advisor portraits and native department briefings, including current issues, map locations, recommendations and plan actions.
- Locked tools are disabled and dimmed with reasons. Native service and transit coverage is displayed during placement and inspection. The coal minimap opens the native survey confirmation; oil and gold retain their separate survey requirements.
- Dedicated urban mine, landfill (three fill stages) and bus terminal meshes. Fishing stations have a visible moored skiff while inactive and moving boats during operations; coastal boat routes are visible beyond the city-centre traffic radius.
- Animated world-space waves, shoreline swash, dusk and night lighting, powered window emission and a bounded set of local street lights. F7 cycles the sky setting. These rendering changes require a real-GPU visual check.
- Music uses the selected volume without the previous extra attenuation, remembers the selected soundtrack and current track, and advances through the playlist. Map size selection persists between visits and restarts.
- Alpha 7 adds a regression suite to the existing Windows and Linux CI jobs. The eight Linux headless suites passed locally; real graphics, audible playback, and target operating-system packaging still require verification.

## Alpha 6 — sidebar and world interaction parity

- Restored the original Stats table (including the native consumer-goods readiness value), all three finance pages, and Eco population, unemployment, starvation, sustainability and FPS graphs. Use the arrow buttons while on the $ tab to cycle Cash flow, Other costs and Population.
- Street actors turn around at route endpoints and recover from road edits instead of disappearing at their destinations; directed lanes permit opposing traffic. Visual overlap and routing at busy intersections still need live stress testing.
- District drawing has a translucent preview, source-matched boundary colours, a name prompt, saved visibility, and mayor work-area boundaries.
- Water now has animated shoreline foam, weather-dependent surface ripples and highlights, moving boat wakes, and persistent vessel paths. The water surface/shore mask and tree placement come from the native tile map. Tree crowns are contained more closely to their land parcel. Fishing stations and ports have dedicated waterfront models aligned to the actual shoreline; operating factories and dock workers gain state-driven animation.
- Mouse wheel and two-finger touchpad scrolling zoom the camera, including high-resolution scroll events and native vertical pan gestures. Pinch zoom remains available; Z + click is no longer needed.
- F10 toggles an internal FPS counter; F8 cycles shadow quality. These controls are a diagnostic alternative to external FPS overlays, not a verified fix for Bandicam's graphics-driver interaction.
- One desktop Actions workflow builds Windows and Linux in parallel, with headless tests and package startup checks. Linux detects a live Wayland socket and uses native Wayland; X11 is used when a Wayland socket is absent and can be explicitly selected.
- Regression tests cover the sidebar data, finance paging, district save/load, street return and road edits, shoreline flags and boat placement. The per-world RNG / save reproducibility issue affects the original shared simulation as well and needs a coordinated 2D + 3D change; this update does not change the economic simulation.

## Alpha 5 (previous)

- Desktop-style tabbed civic windows, native Budget / public services controls and transport fares, including airports.
- Road and other linear tool previews before release; Ctrl swaps the L-shaped route direction, Escape cancels.
- Right drag pans and screen edges scroll.
- Title and UI click effects, animated water, denser weather particles, retuned sunlight and shadow cascades, and operating-state effects for selected buildings.
- CI executes a civic regression test and retains Linux build logs. The AppImage launcher no longer passes the unsupported --main-pack path override.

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

The portable Windows package opens with CityEvolution3D.exe after full extraction.

The workflow in `.github/workflows/desktop.yml` builds on pushes to main, pull requests and manual dispatch. It uses separate parallel Windows and Linux jobs, compiler caches, matching Godot 4.8 templates, headless tests and package startup checks. Both artifacts will appear in the same Actions run. Hardware rendering still needs separate verification.

## Camera and controls

| Action | Control |
|---|---|
| Orbit and tilt | Middle mouse drag |
| Pan | WASD, arrows, right drag, Shift + middle drag or screen edge |
| Rotate | Q / E |
| Zoom | Mouse wheel, two-finger vertical scroll or pinch |
| Toggle orthographic and perspective | O |
| Original sprite comparison | V |
| Enter free flight | F |
| Look and move in flight | Mouse and WASD, Q down, E up, Shift for extra speed |
| Return to building | F or Escape |
| Reset map view | Home |
| Build or inspect | Left click with the selected tool |
| Inspect | Left click with Query tool |
| Route preview | Drag left; Ctrl switches bend, release commits, Escape cancels |
| Hide tall buildings | H |
| Pause, quick save, quick load | Space, F5, F9 |
| Day/night sky mode | F7 |
| Shadow quality | F8 |
| In-game FPS counter | F10 |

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
godot --headless --path game -s civic_test.gd
godot --headless --path game -s alpha6_test.gd
godot --headless --path game -s alpha7_test.gd
```

All eight Linux headless suites passed, including seven scenarios and all six map sizes (50–400), HUD checks at three screen resolutions, construction, camera movement, save/reload, market control, property, City Times, goals, early-era traffic and changing animated meshes, and the holiday clock. See TEST-RESULTS.txt. A graphical desktop was unavailable for interactive testing, shader verification, audio playback and frame-rate checks.

## Credits and licensing

- City Evolution by Levan7 and contributors, based on LinCity-NG and the original LinCity by I J Peters and Greg Sharp.
- This project uses City Evolution’s C++ simulation. Component-level attribution is retained in the corresponding source files.
- The native engine retains its GPL-2.0-or-later license and author notices. See `COPYING.txt`, `COPYING-data.txt`, and `licenses/` for code, asset and dependency terms. Music includes tracks by pronobozo and Robert van Herk.

## Linux AppImage workflow

The Linux AppImage job runs alongside Windows in the desktop workflow. It builds the simulation on Ubuntu 24.04,
runs the seven headless test suites, exports Godot's Linux release, packages an
x86-64 AppImage, and smoke-tests the packaged title screen before uploading.
The AppImage includes the native module, Godot executable and assets; it does
not include an editor or compiler. It targets recent Linux x86-64 systems.

Download the Linux AppImage artifact from a successful Actions run, extract the
artifact ZIP, and launch the AppImage:

```sh
chmod +x CityEvolution-38.3-Godot3D-Alpha7-Linux-x86_64.AppImage
./CityEvolution-38.3-Godot3D-Alpha7-Linux-x86_64.AppImage
```

If FUSE mounting is unavailable, add `--appimage-extract-and-run`. The workflow
tests headless startup, which does not establish GPU rendering parity.


The launcher selects native Wayland when the session provides a Wayland socket.
If a compositor or driver is incompatible, force the X11 backend:

```sh
CE_DISPLAY_DRIVER=x11 ./CityEvolution-38.3-Godot3D-Alpha7-Linux-x86_64.AppImage
```

You can also explicitly set `CE_DISPLAY_DRIVER=wayland`. Headless and explicit
Godot `--display-driver` arguments take precedence.

## Audit notes

The 192/250 literal label audit is a useful checklist, not a feature-parity percentage:
the Godot title/settings/build data is partly generated from desktop JSON, and many
civic controls generate their captions from state. The audit found all 97 original
building IDs. The current source still needs side-by-side live rendering tests, real
Windows and Wayland GPU tests, bidirectional 2D/3D save round-trips, and a shared
per-world RNG implementation with serialized state to establish day-by-day parity.
Run the non-gating native replay diagnostic with
`godot --headless --path game -s audit_replay.gd`. It loads the same save twice and
prints day, population, treasury, technology and building counts without UI frames.
