# Preview 39 Hotfix 1 / Godot 3D Alpha 9.8

Base: Preview 39 / Godot 3D Alpha 9.7. No new save schema. OpenGL remains the default renderer and Vulkan (Mobile) remains experimental.

## Architecture and night lighting
- The shared building mesh shader now distinguishes architectural window panes from equipment, solar-panel and vehicle glass. Window emission follows the same dusk parameter in both camera modes; it does not compete for the camera-local real-light budget. Early buildings can show warm candle/oil light before the electricity network; grid-powered panes emit more strongly.
- Updated housing, agricultural sheds, workshops, offices and civic and religious buildings. Includes the cross-domed Georgian church's drum and entrance windows. Open infrastructure (roads, tracks, monuments, solar arrays, open stations) is not treated as a windowed building.
- The original street and holiday lighting, weather and snow systems are retained.

## Notifications
- The native bridge sends structured simulation messages, and new tech unlocks are grouped. Central acknowledgment dialogs borrow the original 2D game artwork, colors, placement and blue confirmation buttons.
- Important alerts queue instead of replacing an open report. Acknowledgment pauses city days; animation can continue. Includes corruption, fire location, new buildings/tools, requirements, out-of-credit, rocket launch/results, sustainable economy, loss and pollution outbreaks. Ordinary City Times items still use nonblocking banners.
- Ordinary treasury crossings remain news instead of recurring blocking messages, as in the shared core.
- Build unlock alerts are announced once per city session; a loaded city's already available catalogue is not announced again.

## Preview 39 Hotfix 1 (shared simulation)
- Copied the 2D Hotfix 1 simulation changes into the native core, rather than duplicating their rules in the Godot UI. Police unlock at 0.5% tech. Corruption cannot begin until the police tool is available (or a station already exists in an older save); the three-month grace period starts afterward. Advice and mayor logic respect availability.
- Peaceful demonstrations remain possible before fire stations unlock at 1% tech; deliberate civic unrest fires do not. Ordinary fires are not retroactively converted to unrest. Uncontrolled unrest fires can ruin and rebuild civic landmarks; protection and firefighting continue to work.
- Construction/terrain inspection resolves the native resource and its base group using the original 2D sound mapping and available sound samples. Every inspection has a click fallback. Church bells have a short cooldown; the existing effects volume setting and music remain unchanged.

## Branding
- The original City Evolution icon is used by the Godot window, Windows launcher executable resource and existing AppImage desktop icon. The internal Windows engine binary is not the user-facing launcher and is not separately rebranded by a resource editor.

## Verification
- The original 2D Hotfix 1 regression test is built and run by Linux and Windows CI.
- The Godot headless regression checks pane coverage, non-window glass, unlock rules, alert queue, simulation pause, inspection sound resources, market sound resolution and icon.
- The existing comparative OpenGL/Vulkan CI scene gains wide night and notification screenshot diagnostics. These need GPU/CI verification; headless tests cannot certify visual parity.
