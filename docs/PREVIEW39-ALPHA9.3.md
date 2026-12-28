# Preview 39 — 3D Alpha 9.3
## Winter and living water hotfix

- Snowfall now uses independent, locally seeded initial positions and
  continuous real-time motion. The old arithmetic spacing aligned flakes
  in horizontal rows at 1080p. Rain likewise uses independent seeds.
  Weather continues visually while the city simulation is paused, and
  disappears cleanly when the precipitation fade ends.
- Leaf and evergreen snow caps retain green undersides. Distinct upward
  surface masks for leaf crowns and sloped evergreen branches, corrected
  normal transforms and mipmapped material textures reduce streaking and
  aliasing. Winter has less gray fog; roofs, roads and land keep different
  snow accumulation rules.
- New original, GPL-2.0-or-later map water shader. World-space travelling
  waves have a small real height displacement, analytical slope normals,
  close-range ripples, highlights, shallow-bank color, animated foam and
  storm/rain rings. Native shore masks prevent foam on open-water seams.
  Boat wakes remain above the wave peaks. Decorative ponds retain their
  own small ripple effect.
- One water batch per chunk and 32 triangles per tile. The fine wave
  calculations are skipped when fewer than 17 screen pixels cover a parcel;
  extreme zoom uses the existing strategic map. Water is opaque and does
  not copy the screen/depth buffer, use SSR or simulate an FFT ocean.
  Shore depth is stylized, not a real underwater depth/refraction model.
- Larger festive bulbs, brighter colored emission, broader nighttime halos,
  brighter powered windows and warmer visible street illumination. The
  existing capped pools of 24 festive halos and 12 festive point lights
  remain; point lights have no additional shadows.
- Snowball fights are more visible at occupied homes and suitable parks,
  using nearby empty land where available. Children wind up, throw, dodge
  and alternate turns; balls animate along an arc. A starter village with
  an eligible home/park gets at least one pair. People visibility still
  controls children. Up to 32 nearby pairs are animated; no simulation
  rules, save format, holiday calendar or transport paths have changed.

## Source and licensing

No third-party shader files or assets have been imported. The linked
GameIdea stylized water asset/tutorial is a visual reference only:
https://gameidea.org/2026/02/01/creating-a-stylized-3d-water-shader/
Its license (https://gameidea.org/license/) restricts redistribution,
so its shader source is not part of this GPL public repository.

## Verification

The new test checks real flake distribution at 720p, 994p and 1080p,
native water cells and shore masks, single-batch mesh geometry,
winter/clear/rain climate, child animation and festive light bounds.
The desktop workflow adds a software-OpenGL rendered-frame check with
winter, night and shoreline PNGs in Linux diagnostics. Actual physical
GPU appearance and frame rates on Intel UHD 620 / Vulkan / Windows still
require hands-on tests; no hardware speedup is claimed.
