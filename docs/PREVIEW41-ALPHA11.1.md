# Preview 41 — Alpha 11.1: Smooth Mountains

## Changes
- 3D natural soil and forest tiles now share their visual corner elevations, with continuous normals across chunks. Native stored integer elevations, earthworks pricing, water levels, roads and building platforms are unchanged. Genuine abrupt transitions around protected sites and waterfalls remain. Tree origins, terrain ray picking, coverage, routes and camera follow the same smooth mesh.
- The bridge generates indexed terrain and waterfall buffers in native C++, avoiding the previous per-vertex SurfaceTool calls in GDScript. Ground is cached independently from changing building/actor records; production, unrest and occupancy-only changes no longer recreate the entire ground. Visual layer and relief LOD changes retain the ground while rebuilding scenery. Relief refreshes prioritize camera-visible chunks and spread work across updates (5.5 ms check, not a strict cap for a single expensive chunk). Idle animation does not repeatedly mark static geometry dirty. Hover ray results are cached while the camera, pointer and geometry remain unchanged. Natural forest wall geometry is removed where adjacent heights agree.
- Notification textures are preloaded; the acknowledgment panel is composed and fitted before it becomes visible, clipped to its bounds, and cancels an active route drag. VSync is explicitly enabled (also Godot's normal default). The changes address first-show/layout hitches; a physical display or compositor tear is not diagnosed from a screenshot alone.

## Repeatable CPU benchmark
Run with the project and native bridge built, ideally with a separate user profile:

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game -s terrain_performance.gd
```

Godot 4.8, fixed seed 3599589605, 150×150 worlds, the same central 4×4 chunks, three forced refreshes after the cache is warmed. Times in milliseconds; ground and waterfall triangles only, excluding all instanced objects, their shadows and full GPU frame time.

| Measurement | Alpha 11 original | Alpha 11.1 native terrain |
|---|---:|---:|
| Flat, full refresh (median) | 15.01 | 13.28 |
| Alpine, full refresh (median) | 48.10 | 17.87 |
| Alpine, full refresh (range) | 48.06–49.45 | 16.75–20.39 |
| Alpine, unchanged data check (median) | 2.52 | 2.11 |
| Alpine, ground and waterfall triangles | 13,158 | 8,256 |

Approximately 63% lower median CPU rebuild time and 37% fewer ground/waterfall triangles in this specific test, not a promised FPS uplift. CPU measurements vary with machine load; no GPU/display was available for the local test. The renderer remains OpenGL by default, with experimental Vulkan unchanged.

## Verification
- All 21 existing Godot headless regression scripts passed with the updated bridge (including expanded forest corner continuity, cross-chunk seams, unit normals, waterfall buffers, static mesh reuse, idle refresh and first-popup bounds assertions).
- The six native simulation test executables passed. Core `native/lincity` files are unchanged.
- CI is configured to capture both the alpine view and first acknowledgment popup using the actual OpenGL renderer and verify both image files; Windows/Linux release builds and real GPU visual/frame pacing still need confirmation.
- The mesh buffers target official single-precision Godot desktop builds, as used by the project.

## Further work
If GPU timing is still high on the UHD 620, profile forest instances, directional shadows and water first. The existing distance detail settings remain; further tree LOD and worker-thread generation should be driven by hardware profiling. Never read the mutable simulation or create Godot scene nodes from an unsynchronized worker.
