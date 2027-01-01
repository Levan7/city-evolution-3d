# Preview 41 Alpha 11.2 — Freight & Graphics

Published prerelease: `0.41.2-godot3d.11.2`. Based on Alpha 11.1.

## Shared simulation

- Import the actual relevant changes from City Evolution 2D [Preview 41 Hotfix 2](https://github.com/Levan7/city-evolution/commit/16245ffbd5e29c961fc8145c164fc0ea01c3268a), rather than design a second freight economy.
- Markets redistribute labor daily; warehouse freight records local cart and routed cargo volumes, per-commodity route usage and capacity, saturated tiles and connected warehouses. Readiness describes demand coverage, not inventory fill. Qualified cities can attract modest external immigration.
- The **Goods & freight** report is accessible from the HUD; shortage locations can be visited directly. It shows the latest completed warehouse pass, or no data until the first pass after creation/load. Diagnostic counters are transient, not save data.
- Updated Steel Works terminology and transit staffing/advisor logic. No independent changes to tax rates or trade prices.

## Terrain and graphics

- Under Tools choose Raise, Lower or Level terrain in a relief world. Brackets change brush size (1, 3, 5, 7 or 9 tiles per side); click or drag to apply. Backslash selects Level. X selects Query. Cost previews do not charge; successful stamps charge $50 per tile-level changed. A rejected stamp changes nothing; Escape stops further strokes, it does not undo paid work.
- Existing simulation height levels, water and protected infrastructure remain intact. This adds brushes, not a new smoothing/ramp algorithm or undo history.
- Settings → Graphics quality: Performance, Balanced, High (default and equivalent to previous default), Ultra, with individual quality controls and saved preferences. Visual traffic and density controls do not change simulation traffic, economy or population. Ultra retains more distant detail and enables 4× MSAA; it is not recommended for older integrated GPUs.
- OpenGL remains the reference. Vulkan is experimental; no new renderer parity claim. Building animation switch affects the school playground, selected machinery and construction effects.

## Notifications and landmark

- The first news banner in the supplied video briefly extended across the screen height. Its wrapping label was measured by a container before the intended width was set. The banner is now explicitly sized with bounded text and fixed button rectangles before showing. The Review button still opens the full text. Acknowledged event dialogs remain separate.
- **Dracula’s Castle** (formerly Summit castle) is the optional private Gothic landmark on suitable high ground in non-flat generated maps. It may attract tourists and trigger the fictional midnight-visitor story; it does not charge the city when generated. Generation remains off by default and depends on suitable terrain.
- Save/load uses wide-character gzip paths on Windows and replaces existing saves with the completed temporary file. Linux keeps the existing rename behavior.

## Verification

- Local Linux native core and bridge compiled using available system dependencies; the new native freight, labor, migration and atomic terrain brush regression passed.
- All 22 Godot 4.8 headless regression scripts passed locally, including the new first-alert initial and subsequent layout, settings, freight report, terrain brush, Unicode overwrite and failed partial-load checks.
- Both Linux and Windows CI jobs completed successfully in [run 53187459337](https://github.com/Levan7/city-evolution-3d/actions/runs/53187459337). Published ZIP hashes match the CI artifacts. The optional Linux renderer comparison reported an error. Linux CI includes a first-frame news-banner screenshot in addition to the acknowledged dialog screenshot.
- Real GPU and Windows Unicode behavior still need validation. No new FPS estimates are claimed. [Alpha 11.2 release](https://github.com/Levan7/city-evolution-3d/releases/tag/v0.41.2-godot3d.11.2) is now available. Earlier releases remain accessible.
