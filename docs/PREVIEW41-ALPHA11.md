# Preview 41 Hotfix 1 — Hills & Legends (3D Alpha 11 candidate)

Source baseline: City Evolution 2D commit `0c6bc09258357fb3f98ba573ff99e478dda55132`; previous 3D commit `d964490` (Preview 40 Alpha 10.3).
The native terrain generator, grading rules, economy, castle events, new tourism and cable transport are ported from the 2D project, not replaced by simplified graphics-only rules.

## Player-facing changes
- New world: Flat, Rolling hills, Mountainous and Alpine terrain; optional summit castle. Existing flat saves stay flat.
- Terraform using the Land menu or [ / ] / backslash. Real paid terrain edits, protected infrastructure, building foundations and graded road/rail approaches.
- T switches to flat planning; the underlying terrain and simulation remain unchanged. Natural terrain still renders at distant zoom.
- Cable network and stations in Elevated; lake resort and Dracula's Castle in Civic. Native staffing, fares, capacity, costs, resource demand, revenue, tourism, construction restrictions and save behavior.
- Native relief rendered with continuous sloped surfaces, cliff faces and waterfall sheets. Coverage, routes, park and district previews, analysis overlays and incident markers follow elevation. Bridges and traffic sit above the native terrain.
- Native midnight visitor event drives an animated bat and cloaked visitor. Mountain settlements retain nighttime window and street lighting.
- New illustrated help entries. Old saves remain supported by the native load compatibility path.

## Renderer experiment
The supplied Alpha 9.6 color correction was based on same-city software-render captures. Mobile Vulkan still uses different lighting/color-space behavior; adapt the supplied 1D LUT to Mobile only. OpenGL remains the default and visual reference; Forward+ is not calibrated. Set CE_DISABLE_VULKAN_LUT=1 to compare uncorrected Mobile, or CE_VULKAN_CALIBRATION=1 to use the existing daylight trial (without LUT). CI captures all profiles using the very same city save, including clear, winter, dusk, storm and night. Pixel-identical output is not promised; current GPU results are pending.

## Verification
- Native local compilation and upstream catalogue, Preview 39 Hotfix 1, Preview 40, Preview 40 Hotfix 1, Preview 41 terrain and all five public transport mode regressions.
- New Godot regression checks actual relief, terrain picking, saved height data, castle, terrain-following coverage, flat planning and model availability. Existing tests retained.
- Linux AppImage, Windows portable build and visual validation are gated on CI. Real Intel/NVIDIA hardware validation and large-city performance testing remain necessary before claiming visual parity.
