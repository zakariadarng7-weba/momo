# THE LAST PETAL — Expanded World Layout

## Intent
The game world is designed as a large, connected exploration space with distinct regions and story-driven routes. The current implementation is a **layout blockout** intended to establish geography and traversal. It is not a claim of final AAA visual quality.

## Prototype region names — NOT a canonical story route
The following names describe existing level-design blockout regions only. Their numbering/order, adjacency, landmarks and implied events are **not** confirmed by the original narrative and must not be treated as the story chronology or final world map:
- **Forest Prologue**
- **Pinewood Expanse**
- **Floodplain Valley**
- **Post-flood Recovery**
- **Cave Exit Wilderness**
- **Hillside Village** (opening-world blockout inside the Prologue, not a separately streamed region scene)
- **Old Quarry**
- **Overgrown Farmland**
- **Riverside Ruins**
- **Storm Ridge**

The canonical story requires the family rural area/farm, river, park and visitor, truck-related events, gang-related locations, cave with its wooden bridge inside, flood, tornado and final flower/rose location. The user has now approved this major-event layout: **flood → broad recovery/exploration region → cave and internal wooden bridge → broad exterior wilderness region → tornado**. Unrelated encounters and exact landmarks remain source-dependent. The cave bridge must remain inside the cave. See `docs/STORY_BIBLE.md` before placing story events.

## Current code

**Narrative caution:** Current prototype regions and checkpoints are technical blockout content, not proof of original story chronology. Do not assign the park visitor, truck, gang, flood, tornado or final flower to these regions until their exact positions are recovered from the original story.
- Each expanded region is now a separate authored Godot `PackedScene` under `scenes/regions/`. `scripts/world_expansion_builder.gd` loads those scene resources by path and instantiates/unloads them by proximity; the region content is no longer assembled as anonymous child roots inside the streaming manager.
- `scripts/world_region.gd` is the shared scene script. Each region scene supplies its own identity, biome profile, dimensions, terrain amplitude, palette and prop budget. It builds a deterministic heightfield mesh and trimesh collision when instantiated.
- `scripts/world_expansion_builder.gd` creates the additional region foundations, visible props and connecting trail segments. Region roots are now generated when the player approaches and freed after the player moves beyond a larger unload radius (220 m load / 285 m unload), so distant procedural region props are not all resident at once.
- `scripts/forest_prologue.gd` expands the shared ground footprint to cover the new route.
- `scenes/world/forest_prologue.tscn` attaches the expansion builder to the prologue.
- `scripts/world_detail_builder.gd` builds the opening village's walkable house blockouts with door/window openings, simple interior furniture and hinged E-interaction doors. It no longer generates a second cave beside the opening village; the dedicated `CavePassage` region owns the cave shell, bridge and rockfall blockout.
- The mother dog is the playable character; four puppies follow her. The current dog visuals and gait are procedural placeholders pending verification and conversion of the original Blender dog asset.
- Region entry volumes write `visited_<region_id>` flags to the existing save and show a short location message once; the saved flag prevents the introduction from repeating after reload.

## Story source of truth
- `docs/STORY_BIBLE.md` records the source audit, confirmed chronology constraints and unrecovered scene details. It deliberately does not invent the missing story.

## Known limitations
- The prologue and region scenes are separate scene resources, but they are still composed under one active world and are not independently authored terrain tiles with seamless edge stitching. The shared ground and connecting trails remain resident.
- The new terrain is a deterministic noise-based heightfield mesh with collision, not yet a professional sculpted terrain pipeline: it still needs multi-layer PBR materials, biome blending, erosion detail, shoreline shaping, vegetation scattering, LOD and seam validation.
- Region access is currently open; story locks, keys, traversal abilities and mission progression still need to be designed and implemented.
- No Godot executable was available for import, parser, collision or runtime testing in this environment.
- Village NPCs, farmer/chicken behaviours, gang encounters and the story's full farm/park/truck route are not yet implemented. They must be placed from the recovered original story rather than invented.
- The next production step is to replace each region's blockout with optimized authored terrain and modular asset scenes, then introduce region streaming/LOD and verify performance.


## User-approved flood / cave / tornado pacing

The main route now uses a long, connected traversal rather than placing the next hazard immediately outside the previous one. These are prototype world coordinates and level-design spacing, not literal story distances:

| Stage | Region centre (approx.) | Purpose |
|---|---:|---|
| Flood | (12, -292) | Playable river crossing faced by the mother alone; all four puppies remain at the original family home. |
| Post-flood recovery | (40, -470) | Broad higher woodland, winding paths and exploration after the mother wakes elsewhere. |
| Cave | (0, -720) | One connected cave with falling rocks and its wooden bridge inside. |
| Cave exit wilderness | (-35, -965) | Broad exterior traversal after the cave; no immediate tornado trigger at the cave mouth. |
| Tornado | (0, -1240) | Distant approach, gradual storm ramp and survival traversal. |

The flood-to-cave centre spacing is approximately 428 m; cave-to-tornado centre spacing is approximately 520 m, before accounting for the winding route. The actual playable path is longer than the straight-line distance. The trail deliberately bends, and optional quarry, farmland and ruins branches provide exploration without assigning those areas new story events.

The opening world's shared ground has been extended to cover this route. The duplicate cave placeholder is no longer built beside the opening village; `CavePassage` owns the later cave interior and its wooden bridge. The storm is streamed at its later route position. The flood river is positioned in the Floodplain Valley instead of directly beside the opening family area.
