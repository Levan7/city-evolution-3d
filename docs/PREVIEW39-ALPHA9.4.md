# Preview 39 — 3D Alpha 9.4: OpenGL and winter art restoration

## One supported renderer

The Alpha 9.3 user recording shows different brightness, contrast and snow
appearance on OpenGL Compatibility and Vulkan Forward+. These are different
lighting pipelines, not two equivalent backends for the same image. The
previous color conversions and energy calibration did not achieve visual parity.

For this release, both public desktop launchers start **OpenGL Compatibility**
directly. The renderer switch and the process-handoff/restart path have been
removed. Old renderer preferences and obsolete renderer command-line flags no
longer select Vulkan. Wayland/X11 selection, headless options and FPS display
remain. The Godot project itself defaults to Compatibility; the stock Godot
engine binary still includes its other renderers, but they are unsupported for
this game. Existing save slots, settings (except the retired renderer key) and
the old renderer-resume save are retained.

## Winter appearance

- Lower winter lighting exposure and lighter fog, preserving the clear-season
  lighting and nighttime illumination.
- Interpolate the fog density itself to prevent a temporary fog spike when
  changing from snow to clear weather.
- Broad, smooth world-space snow drifts instead of using the strongly textured
  grass image as a snow mask. Restrained cool snow pigments, frosted sage-green
  grass and less bright exposed soil keep texture and contrast visible.
- Evergreen slopes and deciduous crowns retain their green pigments, with
  separate snow thresholds. Roof colors, paths and plowed roads stay readable.
- Muted blue water with less intense shallow-water tint, narrower animated
  shoreline foam and softer highlights. The continuous waves and rain ripples
  from Alpha 9.3 are retained.
- Christmas lights, nighttime lamps, random snowfall, snowmen, children and
  snowball fights remain. No simulation, world generation, save format or
  gameplay balance changes.

## Verification

The existing native-simulation test suites include legacy preference migration,
FPS persistence, legacy save recovery, climate transitions, camera restoration,
holiday geometry, snowball motion and water topology. The launcher checks cover
both display-server selection and old Vulkan flags. Actual shader code bodies
were adapted to GLES3 builtins and compiled/linked with Mesa llvmpipe; isolated
snow albedo samples retain color variation and green conifer slopes. These
tests do not substitute for a full Godot image on a real graphics device.

The Linux CI graphical test captures the winter, clear, night and shoreline
views using Compatibility, with a check for widespread clipped white pixels.
Windows and Linux packaged builds and actual Intel/Nvidia GPU appearance still
need validation. No hardware FPS improvement or pixel-perfect visual result is
claimed.
