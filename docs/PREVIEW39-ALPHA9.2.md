# Preview 39 — 3D Alpha 9.2

Renderer parity and startup hotfix, based on Alpha 9.1.

## Changes

- Settings shows the action **Switch to Vulkan** or **Switch to OpenGL**,
  with a separate indicator of the active renderer and restart requirement.
  The existing FPS toggle and restart-city save continue to work.
- Linux (AppImage and the project launcher) and Windows now select the
  persisted graphics API before Godot starts. OpenGL remains the default
  for new profiles. A failed Vulkan startup before the title is retried
  once with OpenGL; a late crash does not initiate another game.
- The shader now samples the authored detail/mask texture values consistently
  in both renderers and converts the assembled color palette at the output
  boundary, rather than applying inconsistent conversions to the inputs.
  Retuned snow coverage preserves ground texture and evergreen foliage.
  Light energy and weather fog are calibrated for the two renderer paths;
  holiday and powered-window emission uses the correct color space.
- No changes to the C++ simulation, season/calendar rules, maps or saves.

## Launch and recovery

Use the AppImage on Linux or the public `CityEvolution3D.exe` on Windows.
Keep the Windows `CityEvolution3D-game.exe`, its matching PCK and native
DLLs with the launcher. The internal Godot binary is not the normal entry
point. For a forced OpenGL launch after a driver failure:

Linux: `./CityEvolution-39-Godot3D-Alpha9.2-Linux-x86_64.AppImage -- --ce-safe-renderer`

Windows PowerShell: `& .\CityEvolution3D.exe -- --ce-safe-renderer`

The safe launch resets the renderer preference to OpenGL. Explicit engine
arguments are also supported; headless tests bypass the saved renderer.

## Verification

The headless Godot regression tests cover the settings actions, shared
weather inputs, startup receipts and fallback. The Linux launcher test
checks the exact first launch arguments, fallback, explicit overrides
and restart handoffs. CI compiles the Windows launcher and exports both
desktop packages. Headless tests do not validate physical GPU shaders;
the final visual tuning and packaged Vulkan launch must be tested on
real OpenGL/Vulkan hardware before claiming visual parity. Use OpenGL
if Vulkan is unstable or slower on your system.
