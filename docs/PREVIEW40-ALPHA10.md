# City Evolution 3D Preview 40 · Alpha 10

Target source is Levan7/city-evolution-3d at ec0a3cc9. The 2D reference is Levan7/city-evolution at 5c3b01f6.

## Playing the update

* Open Civic to build a ski resort (25% tech, 4×4), a golf course (18%, 4×4) or a concert hall (22%, 3×3). Right-click a tool for its supply requirements. Each venue has a dedicated 3D mesh, lighted panes, comparison sprite and inspection sound.
* Connect road or rail access, deliver workers, goods, water and low-voltage electricity, and collect waste. Operating attractions generate visitor demand for hotels. Skiing earns a winter premium, golf a summer premium, and concerts operate year-round. Advisor, Mayor and neighborhood rules come from Preview 40.
* City Hall → City Outlook offers six direct buttons. Auto starts in spring with an hour of active play per season. Later years use two hours per season. Quick cycles every two minutes. All four seasons can be held manually. Each city stores its choice and timing. Changing scenery leaves farm yields and peak tourism on the simulated calendar.
* The computer calendar gives holiday winter priority from November 15 through January 15 inclusive. In 3D you can select the next mode while the event is active. The selected mode applies after the event.
* Follow a link from an advisor report, property listing, the newspaper or a location alert. The query tool opens the site report. A gold arrow and outline remain when panning or zooming. Click the map to clear them.
* New profiles start with the effects slider at 95%. Existing preferences, the previous effects mix and music volume are preserved.

Back up old saves before overwriting them. Earlier versions cannot represent the three new construction groups.

## Renderer experiment

OpenGL remains the reference. Vulkan is still experimental. To try the submitted calibration, select Vulkan in Settings and start the game with CE_VULKAN_CALIBRATION=1 in its environment. Remove that variable to restore the previous profile. The trial scales daylight sun by 4 and ambient light by 0.8, blending out as darkness goes from 0.35 to 0.90. The supplied measurement covered one snowy daylight scene using software rendering. Other scenes and hardware require review.

The Linux workflow captures the new venues, City Outlook and seasonal views. Its optional Vulkan step compares both profiles with OpenGL in nine scenes using tools/qa/compare-renderers.py. The contributed renderer_compare.py adds a regional check for the clear snowy scene. Region labels reflect a particular camera framing. Review the paired images and reports in Linux-build-diagnostics before adopting any preset as default.

## Regression coverage

The native preview40 executable tests season timing, demand, venue access, supplies, treasury and ledger receipts, closure and save/load. catalogue_smoke constructs all 100 buildable groups. The Godot alpha40_test.gd scenario covers menu registration, illustrated help, geometry, windows, season controls, loading, placement, inspection and marker dismissal. Run the desktop workflow to build Windows and Linux packages.
