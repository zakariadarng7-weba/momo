# THE LAST PETAL — Expanded World Layout

## Intent
The game world is designed as a large, connected exploration space with distinct regions and story-driven routes. The current implementation is a **layout blockout** intended to establish geography and traversal. It is not a claim of final AAA visual quality.

## Regional route
1. **Forest Prologue** — family memory, flower, first tracks, and the initial river crossing.
2. **Pinewood Expanse** — wider forest with alternate trails, clearings, and hidden routes.
3. **Floodplain Valley** — broad lowland around the river, marsh edges, washed-out paths and route changes.
4. **Hillside Village** — six-house settlement, market square and well (existing blockout).
5. **Old Quarry** — excavated rock basin, broken machinery and a route through the hillside.
6. **Overgrown Farmland** — crop rows, isolated farmhouse and return paths toward the valley.
7. **Riverside Ruins** — abandoned homes, collapsed walls and remnants of the old settlement.
8. **Storm Ridge** — exposed high ground and the approach to the storm climax.

## Current code
- `scripts/world_expansion_builder.gd` creates the additional region foundations, visible props and connecting trail segments. Region roots are now generated when the player approaches and freed after the player moves beyond a larger unload radius (220 m load / 285 m unload), so distant procedural region props are not all resident at once.
- `scripts/forest_prologue.gd` expands the shared ground footprint to cover the new route.
- `scenes/world/forest_prologue.tscn` attaches the expansion builder to the prologue.
- Region entry volumes write `visited_<region_id>` flags to the existing save and show a short location message once; the saved flag prevents the introduction from repeating after reload.

## Known limitations
- The world still uses a large shared ground plane and one scene. Procedural region roots now stream in/out by player distance, but they are not yet independent authored scene files or terrain chunks; the shared ground and connecting trails remain resident.
- Most terrain and props are primitive procedural meshes; the geography is a navigable blockout, not authored high-detail environment art.
- Region access is currently open; story locks, keys, traversal abilities and mission progression still need to be designed and implemented.
- No Godot executable was available for import, parser, collision or runtime testing in this environment.
- The next production step is to replace each region's blockout with optimized authored terrain and modular asset scenes, then introduce region streaming/LOD and verify performance.
