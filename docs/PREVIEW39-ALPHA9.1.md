# Preview 39 — 3D Alpha 9.1

## Settings

- **Renderer:** click the renderer button to switch between OpenGL
  (Compatibility) and Vulkan (Forward+). Confirm Apply and restart.
  Godot chooses the rendering API before loading the game; switching it
  cannot be done in place. OpenGL remains the factory default.
- The choice is saved in the normal user preferences. When a subsequent
  launch starts in Compatibility and the saved choice is Vulkan, the game
  automatically starts a new instance using Vulkan.
- If a city is open, a separate Renderer Resume save is written and reloaded
  paused. The original instance waits for the new instance to initialize
  (and reopen the city, if applicable) before quitting. On startup failure
  or renderer mismatch, the original instance remains open and restores
  the current renderer preference. No regular save slots are overwritten.
- **Show FPS counter:** toggle the mouse-transparent, upper-right overlay
  from Settings or press F10. Shows sampled FPS and approximate milliseconds
  per frame. The Mayor/Transport buttons move down only while it is shown.
  Preference persists; the existing Economy FPS graph remains intact.

## Recovery

If the Vulkan driver crashes even after a successful startup, launch the
game with the safe flag. This resets the saved renderer to Compatibility:

Linux: `./CityEvolution-39-Godot3D-Alpha9.1-Linux-x86_64.AppImage --rendering-method gl_compatibility -- --ce-safe-renderer`

Windows PowerShell (from the extracted game folder):
`& .\CityEvolution3D.exe --rendering-method gl_compatibility -- --ce-safe-renderer`

Use the actual executable filename if it differs. The most recent renderer
restart save is also included in Continue's normal recent-save selection.
OpenGL can be selected again in Settings without using a command.

The restart flow is tested with real, independent **headless** Godot
processes on Linux. CI runs the new alpha91_test.gd on both platforms.
Physical Vulkan GPU rendering, visual quality and exported-package
relaunches still require target-machine testing.
