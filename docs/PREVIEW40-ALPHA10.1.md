# Preview 40 · Alpha 10.1 — Living City & Economy Clarity

This update keeps the Preview 40 simulation rates intact and improves the feedback
needed to diagnose a city's operating losses.

* The transport report itemizes road/rail network maintenance and fixed facility
  upkeep, and shows year-to-date construction outlay.
* Double-click a port to open its trade controls. Its inspection and trade
  panels include staffing, stock and current/previous-month trade activity.
  A connected but unstaffed port cannot trade; a connected railway requires at
  least two operational stations before passenger service runs.
* Review links for coordinate-bearing incidents and current water shortages
  navigate to the affected site. Occupied homes without electricity and other buildings flagged by the shared
  electricity-shortage rule show a power warning above the building.
* Parks no longer display a misleading service radius. Park landscaping and
  Gothic residence geometry are redesigned.
* Schools with activity have animated playground scenes during daytime.
  Protests reflect the simulation's civic state. Snowball games stop at night.
  Trains and boats can be visible beyond the near-camera pedestrian region.
* Vehicles, carts, boats and trains have night lighting. Night street-light
  spill is stronger, window and festive emissions are brighter, and ambient
  moonlight is slightly increased. The lighting field remains shared across
  the city rather than adding a dynamic light per object.
* OpenGL remains the reference; Vulkan is experimental. This is not a claim
  of pixel-identical rendering on both backends.

The new alpha101_test.gd regression exercises trade opening, incident navigation,
park coverage, vehicle lamp materials, animation frames, upkeep data and power
warnings. Desktop CI also runs the existing Preview 40 and prior Alpha tests.
