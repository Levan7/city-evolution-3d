# Preview 41 — Alpha 11.3 | Living Streets & Animation Restoration

Development candidate: `0.41.3-godot3d.11.3`. Based on Alpha 11.2.

- Animations are enabled in every graphics preset. The old automatically written building-animation and actor-density preferences are deliberately ignored on upgrade; full city life returns without resetting unrelated settings or saves.
- A single **Settings → Graphics quality → Disable animations (not recommended)** checkbox is off by default. Its explicit opt-out persists across restarts and preset changes.
- Pedestrians, horses and carriages use an independent visual pose clock that advances with native street movement even when the calendar is paused. Mixed street population allocation reserves space for both vehicles and pedestrians when enabled, instead of allowing a correlated random seed to fill all slots with one category.
- Existing schoolyard, farm, manufacturing, mining, forestry, windmill, construction, protest, aircraft, boat, bird, festive and weather effects remain enabled; low water detail retains inexpensive moving ripples. The usual activity, night-time and distant-view restrictions still apply.
- Opt-out hides moving traffic and cosmetic weather/holiday effects, stops decorative motion and leaves static machinery, fire indicators, electricity warnings, seasonal appearance and night illumination. Simulation, budgets, construction progress and native routes are unchanged.
- Local Godot 4.8 headless testing verified all eight walking and horse/carriage pose frames and changing world positions (separate pedestrian and vehicle modes using the previous native library), plus preferences, animation toggle and Alpha 11.2 freight/save checks. CI compiles the new mixed-street allocation and tests both modes concurrently. Real GPU visual and performance checks remain necessary.
- In-game renderer restart now preserves the user's selected simulation speed and traffic preference instead of silently forcing Pause. The child still opens safely paused until the handoff is acknowledged; then it restores the previous speed. A paused city stays paused, but visual pose cycles are independent of the seasonal clock.
- The title screen derives its version from project metadata, rather than displaying the hard-coded Alpha 11.1 label. Advanced graphics is also available from the title settings.
