# Preview 39 — 3D Alpha 9: Winter atmosphere

This is a presentation and audio update to Alpha 8. The native Preview 39
simulation is still the reference; no economic, construction, weather-calendar
or traffic rules are changed.

## Winter presentation

- Both strategy and free-flight cameras share the same sunlight, ambient colour,
  snow and fog. F restores the prior strategy projection and zoom; if the
  player has flown elsewhere, the strategy view follows their new location.
- Holiday decorations follow the native festive state. Roadside trees with
  coloured bulbs, presents, stars, sagging light strands, entrance and eave
  garlands, and plaza trees are 3D geometry. Occupied residences and parks
  can have animated snowball-playing children; snowmen appear with snow cover.
- Christmas bulbs emit light at night with small additive halos and a bounded
  pool of nearby local lights, including on the GL Compatibility renderer.
- Snow accumulates on upward-facing roof surfaces, tree crowns and vegetation
  with textured, world-space patches, leaving walls and roads readable. Fog,
  sunlight, snow, rain and rain audio transition smoothly.
- A rare animated Santa sleigh flies over the city during the native festive
  period, and the existing New Year fireworks are retained. The original
  Santa greeting audio is not bundled here.
- Distant overview, hidden buildings and underground views avoid drawing the
  additional holiday geometry. Lights and child animations are pooled and
  capped for less powerful GPUs.

## Audio

The sound-effect gain is multiplied by 0.93 (a 7% amplitude reduction,
approximately -0.63 dB). This applies to UI, city and weather effects without
altering the saved volume preferences or music gain.

## Checks

Both desktop CI jobs run the new alpha9_test.gd. It exercises the native starter
village, native residence occupancy, holiday models and animation, lights,
camera projection restoration, shared fog, climate and weather transitions,
seasonal cleanup and the exact sound-effect multiplier. Alpha 7's day/night
test now allows the intended transition to finish before checking light energy.

Local headless Godot 4.8 and native simulation checks passed. Visual appearance,
GPU performance, audible balance and exported Windows/Linux packages still
require testing on the target systems.
