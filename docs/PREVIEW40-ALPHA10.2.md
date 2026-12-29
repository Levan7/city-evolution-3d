# Preview 40 · Alpha 10.2 — Electricity Warning Hotfix

* Fix the missing electricity warning on unoccupied residences: the native
  scene data carries a dedicated power-shortage bit independent of occupancy.
  The icon takes its state from actual daily electricity consumption, not
  whether a home has tenants.
* The residence inspector reports no electricity delivered even when vacant,
  and shows the stored low-voltage stock and daily power requirement.
* Vacant residential windows no longer emit nighttime candlelight; residential
  Christmas decorations appear once the house is occupied.
* This does not change power generation, distribution, costs, migration or
  the shared 2D simulation. Occupied buildings can still show decorative
  candle/oil light before electrification, without being marked powered.
* Existing saves remain compatible. Regression coverage exercises three
  isolated houses over multiple days, save/reload, the warning pool and the
  transition when one house consumes a controlled test supply.

OpenGL remains the reference; Vulkan is experimental.
