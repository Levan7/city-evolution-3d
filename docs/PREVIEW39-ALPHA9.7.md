# City Evolution 3D · Preview 39 · Alpha 9.7

## Playing the update

- Select a monument to see the labor delivered toward its 350,000-unit construction cost. A hoist runs while the crew works. At 20% intervals the site grows, and at completion the scaffold gives way to a gilded cap. Existing cities use their saved progress.
- With the Query tool, double-click any market tile to choose which products it receives and supplies locally. Apply commits both columns. Cancel leaves the rules alone.
- Drag the title strip on city reports. Open City Hall, The City Times and Past issues, then close the archive to return to the newspaper. The archive scrolls within the window.
- Press N to review the latest 64 alerts in this session. Unlocks, corruption, outbreaks and other city events have their own banner.
- Use the finance panel to distinguish cash balance, previous annual results, monthly operations and outstanding missing funds. Transport report breaks down estimated monthly fixed charges. Check upkeep in the build menu before expanding. The Preview 39 operating rates are unchanged.

## Art and rendering

The catalogue now distinguishes production sites, shops, transit, civic landmarks, campuses, sports venues, homes and offices by geometry. Look for a terraced ore pit, a pottery kiln and drying bench, the smith's hammer, a Georgian cross-domed church and a launch gantry. Active mine skips, saws, pumpjacks and hammers use cached meshes. Buildings with similar purposes can still share architectural components.

Nearby and distant lamps in loaded city chunks contribute to the same world-space light texture. Additive halos draw in one batch. This approximates pools of light without a moving quota of real-time light sources. OpenGL remains the reference and Vulkan is experimental.

## Verification

Run the desktop workflow for Linux and Windows. The new alpha97_test.gd exercises the catalogue's default vertex arrays, moving parts, a saved monument across construction thresholds, market controls, window navigation, a simulated unlock and treasury reporting. The rendered OpenGL test checks lamp transforms. Compare actual night scenes on each driver before claiming visual parity.
