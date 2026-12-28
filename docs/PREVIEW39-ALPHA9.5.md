# Preview 39 — 3D Alpha 9.5: Living weather and winter atmosphere

## Restore the old F-camera atmosphere

Alpha 8 disabled environmental fog for the normal orthographic city camera
and enabled it for free flight, with a weather fog density of 0.0073.
Later builds unified the camera lighting but Alpha 9.4 reduced winter fog
to about 0.002 and greatly restricted snow on evergreen slopes and roofs.
This is a credible source of the reported loss of the earlier winter look.

Alpha 9.5 restores noticeable cold aerial perspective (about 0.00485 fog
at full snow), through the same climate profile in either camera mode.
Flying still changes the perspective and visible distances, not the weather
or snow. The density remains interpolated through weather changes. Restore
substantial snow on sloping conifer boughs, deciduous crowns and pitched
roofs, retaining exposed foliage, roof textures and plowed roads. Snow
drifts are continuous in world space and grass/bare soil share the winter
palette to avoid a parcel checkerboard. Preserve lights, trees, snowmen,
snowball play, the animated shoreline and the original climate calendar.

## Living weather

- Drifting density-shaded cloud banks and subtle moving cloud shadows over
  terrain and water. A single procedural noise texture and one flat,
  depth-shaded cloud layer give an impression of volume without actual
  volumetric ray marching. The layer fades when above it so cities stay
  readable. It is most visible when looking towards the sky in free flight.
- Rain darkens pavement and roofs with localized wet sheen, stronger
  specular highlights and gradual surface drying after rain stops. There
  are no scene-color copies or planar reflections.
- Rooted vertex sway on natural trees, forestry conifers, shrubs and farm
  crops. Wind intensity follows weather; buildings and other rigid models
  are unchanged.
- Darker storm skies, fog and stronger wind-driven precipitation. Each
  native lightning event creates a short-lived world-space bolt with three
  branches, a soft halo, a subtle light pulse and existing thunder sound.
  In standard 3D the old screen-space flash is not drawn.
- OpenGL Compatibility remains the supported renderer on both platforms.
  No Vulkan switch, numerical simulation, balance, calendar, save format
  or gameplay changes. The simulated and real-world holiday conditions
  still govern snow, not a new parallel weather system.

## Validation and limits

14 Godot 4.8 headless test suites pass, including the new alpha95_test.
The new tests check atmosphere preservation across F, wind geometry
weights, cloud drift, wetting and drying, and the transient lightning mesh.
The model, water and cloud shader bodies also compiled as adapted GLSL ES
3.0 on Mesa llvmpipe. This is a shader syntax check, not the actual Godot
material pipeline or a visual comparison.

Linux CI now captures both winter cameras, a storm and the cloud view in
addition to the existing winter, summer, night and shoreline screenshots.
This workspace has no graphical display or real GPU, so exact appearance
and FPS on the Intel UHD 620 and GTX 1050 Ti still need user verification.
The old F-camera look is the artistic target, not a pixel-perfect
reproduction of the Alpha 8 renderer.
