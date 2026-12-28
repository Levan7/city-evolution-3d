# Preview 39 — 3D Alpha 9.6: Soft clouds and experimental Vulkan

## Protect the Alpha 9.5 appearance

The Alpha 9.5 OpenGL screenshot is the art direction. No snow coverage,
terrain palette, vehicle, building, wet-road, snowfall, vegetation, light or
water material settings were removed or changed for Compatibility. Free
flight uses the same weather and lighting as the city view.

## Remove the visible horizontal cloud cutoff

At some zooms the horizontal cloud layer intersects the camera's near
clipping plane. That can cut across several cloud banks as a straight line.
The cloud shader now feathers opacity towards zero at the camera near plane
in view space, without discarding the rest of the cloud layer. Its fade is
scaled with the zoom and pixel derivatives so a narrow edge does not return
at wide zoom, differing resolutions or in perspective. Existing distant
edge fades and drifting cloud shadows remain. Only the cloud plane uses this
fade; the water, terrain and other objects are unchanged. This is a targeted
fix for the likely source of the line in the reported screenshot.

## Vulkan as an opt-in experimental choice

OpenGL Compatibility remains the default and reference. Settings offers
“Switch to Vulkan (experimental)” and “Switch to OpenGL”. Vulkan uses
Godot's lighter Mobile renderer, not the old Forward+ pipeline. Mobile is
available for desktop and does not require us to change the simulation
or 3D models. Both APIs use the same original art and weather parameters.

The light compensation is different from the previous attempts: Godot's
Compatibility pipeline blends some shadowed lighting contributions in sRGB,
whereas RenderingDevice blends in linear space. For Vulkan only, a bounded
approximation of that composition increases the sun contribution, retaining
ambient/shadow energy, the material color conversions and the winter fog.
At night the compensation fades away. This is an initial calibration, not
a pixel-perfect match; actual shadow filtering, transparency and tone
mapping differ by renderer, and physical GPU verification is necessary.

The new preference is separate from the retired Forward+ preference. Both
public launchers start the chosen renderer directly at future boots. When
switching with a city open, the game saves to a separate restart save and
reopens it paused; ordinary save slots are not overwritten. Failed initial
Vulkan launch can recover to OpenGL. A failed user-requested switch keeps
the original window open. The FPS toggle and Wayland/X11 support remain.

## Testing

- 15 headless Godot 4.8 test suites, including checks that the OpenGL
  directional illumination is bit-for-bit unchanged, Vulkan compensation
  is bounded and the cloud near fade works for multiple camera sizes.
- Linux launcher tests cover direct Vulkan startup, fallback once,
  no restart loop after title, old preferences, explicit API and headless.
- The changed cloud shader body was adapted to GLSL ES 3.0 and compiled
  with Mesa llvmpipe; the actual Godot graphical pipeline is tested by CI.
- The Linux workflow captures six corresponding city images in OpenGL and
  Vulkan (wide/close winter, F, clear, storm, and night), outputs brightness,
  saturation, clipping and color error comparisons, and flags large
  deviations. Vulkan diagnostic failure does not prevent the supported
  OpenGL build from being exported.
- No new external assets, simulation data, save format changes or
  proprietary shaders. No real GPU or graphical display was available
  locally. The actual cutoff fix, Vulkan appearance, Windows restart and
  performance on Intel/Nvidia still need verification. Do not advertise
  visual parity until the screenshots and hardware tests confirm it.
