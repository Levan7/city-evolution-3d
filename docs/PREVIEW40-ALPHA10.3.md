# Preview 40 — Alpha 10.3 | Living Coasts & Bridges

The native simulation is synchronized with City Evolution 2D Preview 40 Hotfix 1
(commit [294681e](https://github.com/Levan7/city-evolution/commit/294681e4cb2670a6cbd5a3fa2dea72db1f6ec28c)).
The 3D edition keeps its own interface, packaging and existing City Evolution 3D save directory.

- Connected freight and staffed markets serve low-volume goods demand before reserves, preserving goods and local trade permissions.
- Pottery retries immediately on restock; blacksmiths no longer take the artificial production break.
- Police stations may be built on credit once technology permits. Operating expenses and the rest of the credit rules are unchanged.
- Council reports identify homes and other consumers short of goods, precise missing quantities, goods held in distribution and transport, and production blockers.
- City Times has a clickable current issues report, monthly city history and a separate incident archive, with save-compatible parsing.
- Fishing boats stop at fishing grounds; coastal boats, animated anglers and birds are scenic, not additional economic production. Up to four container freighters sail between ports and genuinely open coastline; bridges obstruct navigation as in the 2D edition. Ocean voyages are hidden while off-map.
- Native track, road and rail bridge cells now show raised timber, masonry and steel structures respectively, with guardrails, piers and sloping adjacent land approaches. Vehicles, pedestrians, rail traffic and street lamps follow the bridge profile. Existing bridge tiles render automatically without rebuilding.
- OpenGL remains the reference renderer; Vulkan is experimental.

## Regression checks

The new native Preview 40 Hotfix 1 integration test verifies freight conservation and connected delivery, market staffing and permissions, pottery restocking, police credit and tech locks, coastal route obstruction, fishing timing, and newspaper parsing. The Godot Alpha 10.3 test exercises real native track, road and rail bridge construction, water retention, approach and deck heights, wildlife geometry, and City Times windows. Both Linux and Windows CI include these checks.
