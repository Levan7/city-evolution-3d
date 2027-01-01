# City Evolution 3D

**Build a city. Shape its future.**

*An open-source city-building and economic simulation by Biscuit Maker Games.*

City Evolution 3D is the Godot-powered edition of [City Evolution](https://github.com/Levan7/city-evolution), a free and open-source city-building simulation. It combines the native C++ simulation with fully three-dimensional buildings, a freely movable camera, evolving transport, dynamic weather and seasonal city life.

[![Desktop builds](https://github.com/Levan7/city-evolution-3d/actions/workflows/desktop.yml/badge.svg)](https://github.com/Levan7/city-evolution-3d/actions/workflows/desktop.yml)
[![Current prerelease](https://img.shields.io/badge/Preview%2041-Alpha%2011.2-2a7774)](https://github.com/Levan7/city-evolution-3d/releases/tag/v0.41.2-godot3d.11.2)
[![Support on Ko-fi](https://img.shields.io/badge/Support-Ko--fi-ff5e5b)](https://ko-fi.com/levan4kgaming)

[**Download**](#download) · [**Player Wiki**](https://github.com/Levan7/city-evolution-3d/wiki) · [**What's New**](#whats-new-in-preview-41) · [**2D Edition**](https://github.com/Levan7/city-evolution) · [**Report a Bug**](https://github.com/Levan7/city-evolution-3d/issues) · [**Support Development**](https://ko-fi.com/levan4kgaming)

![City Evolution 3D Preview 41 Alpha 11.2 — illuminated winter settlements and snowy coastal hills at night](docs/screenshots/preview41-alpha11.2-winter-night.webp)

*Actual in-game screenshot, Preview 41 Alpha 11.2 — winter night, connected villages and illuminated streets.*

## Download

**[Current prerelease: Preview 41 — Alpha 11.2 | Workforce, Freight & Graphics](https://github.com/Levan7/city-evolution-3d/releases/tag/v0.41.2-godot3d.11.2).** Both Windows and Linux packages passed the desktop build workflow.

| Platform | Package |
| --- | --- |
| Linux x86-64 | [AppImage build](https://github.com/Levan7/city-evolution-3d/releases/download/v0.41.2-godot3d.11.2/CityEvolution-41-Godot3D-Alpha11.2-Linux-AppImage.zip) |
| Windows x86-64 | [Portable ZIP build](https://github.com/Levan7/city-evolution-3d/releases/download/v0.41.2-godot3d.11.2/CityEvolution-41-Godot3D-Alpha11.2-Windows.zip) |

See [Releases](https://github.com/Levan7/city-evolution-3d/releases) for published packages and release history, or the [successful Alpha 11.2 Actions run](https://github.com/Levan7/city-evolution-3d/actions/runs/53187459337) for the CI artifacts and diagnostics. Both desktop ZIPs are attached directly to the prerelease, and their SHA-256 digests match the CI artifacts.

This is an **alpha / prerelease** edition. OpenGL is the reference renderer; experimental Vulkan may differ in appearance or performance. Keep a backup of your city saves.

## What's new in Preview 41

### Alpha 11.3 — Living Streets & Animation Restoration (development candidate)

- Restore city animation by default across every graphics preset; explicit opt-out only.
- Preserve simulation speed and traffic during renderer changes, restore moving pedestrian and horse poses, and display the actual build version in the title menu.
- See [Alpha 11.3 development notes](docs/PREVIEW41-ALPHA11.3.md). Published downloads above remain Alpha 11.2 until the new packages are validated.

### Alpha 11.2 — Workforce, Freight & Graphics

- Synchronized the native economy with 2D Preview 41 Hotfix 2, including market labor redistribution, actual warehouse freight diagnostics, immigration, labor readiness and the Steel Works name.
- Goods & freight report distinguishes local deliveries from routed warehouse cargo and shows route capacity, congestion and actionable shortages.
- Terrain brushes (1×1 to 9×9) with cost preview, drag placement and protected infrastructure; X restores the inspection tool.
- Graphics presets and independent controls for shadows, terrain, water, traffic, vegetation, precipitation, MSAA, VSync, frame rate and selected building animations.
- Fixed the first news banner's temporary screen-height layout; renamed the optional world-generation landmark to Dracula’s Castle; hardened Windows Unicode save handling.
- See [Alpha 11.2 development notes](docs/PREVIEW41-ALPHA11.2.md), the [freight and economy guide](https://github.com/Levan7/city-evolution-3d/wiki/Economy-workforce-and-freight) and the [release notes](https://github.com/Levan7/city-evolution-3d/releases/tag/v0.41.2-godot3d.11.2).

### Alpha 11.1 — Smooth Mountains & Performance

- Woodlands now follow a continuous, smoothly shaded terrain surface instead of forming individual stepped platforms. Native construction levels, water, grading and existing saves are preserved.
- Native indexed mesh generation, independent ground/scenery caches, visible-first chunk updates and a per-update relief rebuild budget reduce CPU spikes. Animation-only ticks no longer rescan static terrain.
- First acknowledged notifications are fully laid out before display; their textures are preloaded, and VSync is explicitly enabled. Hardware/compositor confirmation is still needed.
- In a fixed 150 × 150 alpine benchmark, median full terrain refresh decreased from 48.10 ms to 17.87 ms (about 63% lower CPU time); ground and waterfall triangles decreased by about 37%. These are CPU/geometry measurements, not a guaranteed FPS increase.
- See [Alpha 11.1 development and benchmark notes](docs/PREVIEW41-ALPHA11.1.md).

### Alpha 11 — Hills & Legends

- Integrated the native simulation of 2D Preview 41 Hotfix 1, including natural terrain, paid earthworks, terrain grading, cable transit and tourism at lake resorts and Dracula’s Castle.
- Mountainous and alpine worlds have true 3D relief, cliffs and animated waterfalls; hills, routes, coverage, districts, parks and incident markers follow the terrain.
- Cable-car cabins, new building models and the midnight castle visitor animation.
- Mobile Vulkan receives the supplied experimental color-correction curve; OpenGL remains the unchanged default reference. Same-save CI comparisons include the uncorrected profile.
- See [Preview 41 Alpha 11 development notes](docs/PREVIEW41-ALPHA11.md) for testing status, controls and limitations.

## What's new in Preview 40

### Alpha 10.3 — Living Coasts & Bridges

- Integrated the 2D Preview 40 Hotfix 1 economy and city-services changes: low-volume goods delivery, market staffing and trade permissions, faster workshop recovery, and police construction on credit after unlocking.
- The City Times separates current problems with clickable locations, monthly city history and incident reports.
- Fishing boats stop at fishing grounds; small coastal birds and ocean-going container ships animate on navigable water.
- Track, road and rail river crossings now have raised bridge decks, visible supports, guardrails and approach ramps. Traffic follows the deck height.
- The updated native and Godot regression tests run in both desktop CI jobs. Existing 3D saves retain their location.

### Alpha 10.2 — Electricity Hotfix

- Fixed missing electricity warning icons on vacant and newly built residences. Supply status is independent of occupancy.
- The residence inspector now displays stored electricity and daily power requirements, including when a house is unoccupied.
- Vacant houses remain dark at night and receive residential Christmas decorations only after residents move in.
- Existing occupied homes can still use warm candle or oil lighting before electrification. Decorative illumination is not counted as electrical supply.
- The shared electricity distribution, generation and economy rules are unchanged.
- Regression tests cover isolated houses, their power warnings, actual consumption and save/reload.

### Alpha 10.1 — Illuminated Cities

- Brighter illuminated windows, streetlights, Christmas lights and nighttime ambient lighting, using a shared world-space illumination field.
- Nighttime lights on cars, horse-drawn carts, trains and boats. Train and boat visibility extends beyond the near-camera pedestrian area.
- Animated school playgrounds during daytime, animated protests based on civic conditions, and snowball games that stop at night.
- Redesigned Gothic residences and landscaped city parks. Park selection no longer displays an incorrect service radius.
- Theft, water shortages and other location-linked notifications can take the player to the affected site.
- Double-click a port to open its trade settings, with workforce, stock and import/export activity visible.
- Clearer economic reports with fixed transport upkeep, road and rail maintenance and construction expenditure.

### Alpha 10 — Four Seasons and Tourism

- Three new simulated attractions: **ski resorts, golf courses and concert halls**, with dedicated 3D models, resource requirements and visitor demand.
- **City Hall → City Outlook** offers automatic, quick and manual seasonal controls. Spring, summer, autumn and winter can be selected directly, and seasonal preferences persist with the save.
- The automatic cycle starts with one hour of active play per season; subsequent cycles use two hours per season. Quick mode cycles every two minutes.
- November 15 through January 15 inclusive gives the holiday winter event priority. Farm yields and tourism demand follow the simulation calendar rather than a manually selected visual season.
- Advisor, property, newspaper and incident links can highlight and navigate to sites across the map.
- Preview 40 simulation and catalogue updates, illustrated help and optional Vulkan daylight calibration.

Read the detailed development notes: [Alpha 10](docs/PREVIEW40-ALPHA10.md) · [Alpha 10.1](docs/PREVIEW40-ALPHA10.1.md) · [Alpha 10.2](docs/PREVIEW40-ALPHA10.2.md) · [Alpha 10.3](docs/PREVIEW40-ALPHA10.3.md). [Preview 39 development notes](docs/) are also available.

## Player wiki

Explore the [City Evolution 3D player wiki](https://github.com/Levan7/city-evolution-3d/wiki) for gameplay guidance and edition-specific controls:

- [Getting started and controls](https://github.com/Levan7/city-evolution-3d/wiki/Getting-started-and-controls) — installation, camera, keyboard, save locations.
- [Economy, workforce and freight](https://github.com/Levan7/city-evolution-3d/wiki/Economy-workforce-and-freight) — local deliveries, actual warehouse routes, trade and budget.
- [Terrain, weather and graphics](https://github.com/Levan7/city-evolution-3d/wiki/Terrain-weather-and-graphics) — terrain editing, seasonal controls, graphics presets and performance.
- [Release history](https://github.com/Levan7/city-evolution-3d/wiki/Release-history) — milestones and release links.
- [Original 2D wiki](https://github.com/Levan7/city-evolution/wiki) — shared economy and building encyclopedia; visuals and interface are edition-specific.

## Game features

- **City simulation:** population, housing, employment, industry, agriculture, goods, water, electricity, taxes, budgets, property values and trade.
- **Transport:** roads, tracks, railways, buses, metro and elevated networks; era-appropriate horses, carriages, motor vehicles, trains and watercraft.
- **City government:** City Hall, districts, mayor policies, public services, advisor portraits and reports, elections, corruption, crime and the City Times.
- **Living environment:** day and night, seasonal foliage and snow, animated shoreline waves, clouds, rain, thunderstorms, animated vehicles and festive decorations.
- **3D presentation:** orthographic and perspective cameras, free flight, procedural 3D models, terrain and building materials, and an optional original-sprite comparison view.
- **Desktop controls:** touchpad and mouse zoom, draggable civic windows, native map overlays, FPS statistics, configurable sound and renderer settings, and native save/load.

The 3D edition shares City Evolution's native simulation; it is not a separate simplified economic model. The 2D and 3D interfaces and presentation continue to evolve, so full feature and visual parity is not yet certified.

## Getting started

### Linux

Download and extract the AppImage artifact. Make the AppImage executable and launch it:

```sh
chmod +x CityEvolution-41-Godot3D-Alpha11.2-Linux-x86_64.AppImage
./CityEvolution-41-Godot3D-Alpha11.2-Linux-x86_64.AppImage
```

If FUSE is unavailable, use `--appimage-extract-and-run`. The launcher automatically selects Wayland when appropriate. To force X11:

```sh
CE_DISPLAY_DRIVER=x11 ./CityEvolution-41-Godot3D-Alpha11.2-Linux-x86_64.AppImage
```

### Windows

Extract the complete portable ZIP to a folder, then run `CityEvolution3D.exe`. Do not move the launcher away from the other files.

Choose **New world** for a fresh city or open a supplied scenario. Open Settings to change audio, FPS display and graphics options.

## Controls

| Action | Control |
| --- | --- |
| Pan | WASD, arrows, right drag, Shift + middle drag, or screen edge |
| Orbit and tilt | Middle mouse drag |
| Rotate | Q / E |
| Zoom | Mouse wheel, two-finger vertical scroll or pinch |
| Orthographic / perspective | O |
| Free flight / return | F |
| Original sprite comparison | V |
| Reset view | Home |
| Build / inspect | Left click |
| Return to Query | X |
| Terrain brush size | `[` / `]` |
| Level terrain | Backslash |
| Trade settings | Double-click a market or port |
| Route preview | Drag left; Ctrl switches bend; Escape cancels |
| Hide tall buildings | H |
| Alerts | N |
| Help | F1 |
| Pause | Space |
| Quick save / quick load | F5 / F9 |
| City Hall / Mayor | F6 |
| Budget | F7 |
| Cycle automatic sky / day / night | Shift + F7 |
| Shadow quality | F8 |
| FPS statistics | F10 or Settings |

Flight captures the pointer and disables construction while exploring. Use F or Escape to return to normal building controls.

## Saves and renderer settings

The 3D edition uses a separate Godot user data directory and the shared gzip XML city format. On typical installations:

- **Linux:** `~/.local/share/godot/app_userdata/City Evolution 3D Alpha/` (or the equivalent XDG data directory)
- **Windows:** `%APPDATA%\Godot\app_userdata\City Evolution 3D Alpha\`

Back up saves before loading them in a different edition or version. Older versions may not recognize newer building groups.

OpenGL Compatibility is the recommended renderer. Vulkan (Mobile) remains experimental and can be enabled through Settings; a restart is required. Settings → Graphics quality offers Performance, Balanced, High and Ultra along with individual quality options. See [terrain and graphics guide](https://github.com/Levan7/city-evolution-3d/wiki/Terrain-weather-and-graphics) and [Alpha 11 renderer notes](docs/PREVIEW41-ALPHA11.md). The APIs are not guaranteed to render identically.

## Build from source

Requirements: Godot 4.8, CMake 3.24+, Ninja and a C++17 compiler. Linux requires zlib development headers; Windows builds use MinGW-w64 UCRT64. The CMake configuration downloads its native dependencies. No SDL3 or godot-cpp build dependency is required.

```sh
cmake -S native -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build --target city_bridge --parallel 4
godot --headless --path game --import
bash Play.sh
```

On Windows build the native DLL before importing the Godot project. The [desktop workflow](.github/workflows/desktop.yml) builds Windows and Linux in parallel, runs native and Godot regression tests, exports the game, and smoke-tests the packaged applications.

For example, to run the current Godot regression suites:

```sh
godot --headless --path game -s alpha40_test.gd
godot --headless --path game -s alpha101_test.gd
```

## Development status

Alpha 11.2 passed both Windows and Linux desktop CI jobs, and the two published ZIPs have SHA-256 hashes matching the CI artifacts. All 22 local Godot headless regression scripts passed, including the first-news-banner layout and freight tests; the new native freight, workforce, immigration and terrain brush regression passed. The optional Linux renderer comparison reported an error; OpenGL remains the reference renderer. Hardware and real Windows Unicode save behavior still need testing. Headless tests and package startup checks do not guarantee visual parity, performance or audio behavior on every GPU and operating system.

Known limitations include differences between 2D and 3D interfaces, remaining model and animation improvements, experimental Vulkan rendering, and the need for broader long-running economic and save-compatibility tests. Report bugs with your operating system, renderer, game version, screenshots and (when possible) a copy of the affected city save.

[Report an issue](https://github.com/Levan7/city-evolution-3d/issues) · [Read earlier port development history](https://github.com/Levan7/city-evolution-3d/blob/4ef1646ccc437b560c76f9a8ea6e5617dfc9c95d/README.md)

## Credits and licensing

City Evolution is developed by Levan7 and contributors, based on LinCity-NG and the original LinCity by I J Peters and Greg Sharp. City Evolution 3D retains the shared C++ simulation and corresponding component-level attribution.

The native engine retains its GPL-2.0-or-later license and author notices. See [COPYING.txt](COPYING.txt), [COPYING-data.txt](COPYING-data.txt) and [licenses/](licenses/) for code, art, audio and dependency terms. Music includes tracks by pronobozo and Robert van Herk.

If you enjoy the project, consider [supporting City Evolution on Ko-fi](https://ko-fi.com/levan4kgaming).
