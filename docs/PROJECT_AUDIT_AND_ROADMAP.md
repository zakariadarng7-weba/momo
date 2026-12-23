# THE LAST PETAL — Repository Audit & Development Roadmap

Audit target: `ai/the-last-petal-foundation` at commit `beffb012a520c24ec06870362aa89d1eb9c2f1cb`.

## 1. Repository inventory

The recursive Git tree currently contains 782 entries: 36 directories and 746 files.

| Content | Inventory | Current integration |
|---|---:|---|
| Godot project | 1 `project.godot` | Godot 4 Forward+ renderer target, mobile GL Compatibility fallback and two autoloads |
| Godot scenes | 8 `.tscn` | Main menu, forest prologue and six streamed region scenes; village/cave set pieces are still assembled by scripts |
| GDScript | 18 | Player, dog followers, procedural dog gait, world streaming/terrain, village doors, cave bridge, flood, tornado, audio, saves and story triggers |
| Blender | 14 `.blend` plus 1 backup `.blend1` | Original dog, tree, flower and world assets are preserved; the dog file is intentionally not used for the mother until breed/rig are verified |
| GLB | 1 | `other model/tornado_2.glb` is referenced by the storm controller |
| ZIP archives | 38 | Four under `human/`, 34 under `other model/`; not extracted or integrated as Godot scenes |
| Audio | 41 MP3 files | Selected ambience, water, flood, cave, tornado and collapse clips are wired; no full listening/licence audit yet |
| Simulation caches | 617 VDB files plus one Ember cache | Concentrated in the explosion asset package; not wired into the gameplay scene |
| Loose image textures | 0 in the repository tree | Materials may be embedded in Blender/GLB/ZIP content; not verified |

The inventory establishes filenames, extensions and sizes. It does **not** establish that a Blender model has a usable rig, correct scale, clean topology, PBR textures, or working animation clips. Binary asset contents and their licenses still require inspection in Blender and the original asset documentation.

## 2. What is implemented in code

- Main menu with Begin Journey, Continue and Quit.
- Script-generated forest prologue, basic sky/fog/sun, a flat ground collider, procedural fallback trees, river plane, plank bridge, cave silhouette and distant storm landmark.
- Third-person CharacterBody3D movement, mouse camera, sprint, raycast interaction and pause menu.
- The mother dog is now the playable character; four puppies follow her using formation offsets and basic separation. They currently use temporary procedural dog silhouettes and a speed-driven gait, not verified skeleton rigs.
- Interactable flower and story-message triggers.
- ConfigFile save data for story flags and a checkpoint name.
- The tornado GLB has embedded skins and an animation clip; the controller now attempts to play that clip, adds story-gated radial/tangential wind, tree sway, lightning and positional wind audio.

These are implementation observations from source inspection, **not claims of successful runtime behavior**. No Godot executable or project test result was available during this audit pass.

## 3. Critical gaps and risks

### Visual world
- The forest and six expanded regions remain procedural blockouts. Six separate PackedScenes stream by distance; noise heightfields have generated collision, and tree instances now have a basic wind-sway response. Terrain is not sculpted production art and has no seam/LOD pipeline.
- River has a water Area3D, directional current, mother-dog swimming mode, checkpoint-triggered gradual water rise, drifting timber visuals and positional river/flood audio. It still lacks buoyancy, drag, splash/foam simulation, physical debris and flooded navigation changes.
- Cave is an explorable scripted tunnel blockout with rock forms, lighting, positional drip ambience and a physics-driven bridge-collapse span; it is not yet an authored geological environment or polished cinematic.
- Flood now starts from the flooded-crossing story checkpoint and raises the water surface gradually; the system remains a prototype without fluid simulation, buoyancy or route/nav changes.
- Storm uses the original animated GLB candidate, procedural atmospheric layers, lightning, positional wind audio, radial/tangential force response on actors and basic tree sway. Dynamic debris, structural damage, rain particles and verified physics tuning remain outstanding.

### Characters and gameplay
- The playable mother dog and four puppies have temporary procedural silhouettes and a gait controller. No verified dog skeleton/clip set, father model, farmer/chicken rigs, park visitor or gang NPCs are connected.
- Puppy follow remains direct steering rather than NavigationAgent3D pathfinding. The mother has basic stamina, sprint and jump controls; obstacle avoidance, dog commands, fatigue states, individual puppy personalities and professional animation blending remain outstanding.
- Six village house shells now have walkable interiors, hinged doors and simple furniture, but there are no validated NPC models or behaviours. Combat/stealth, full dialogue, facial acting, polished cinematics and the complete ending remain outstanding.

### Persistence and audio
- The original forest startup overwrote the saved checkpoint, and Continue always restarted at the default spawn. Fixed in this pass with checkpoint-aware spawning.
- Escape could not reliably resume while the tree was paused because the player node stopped processing input. Fixed by allowing the player node to process input while paused; physics movement still exits early during pause.
- Selected audio now uses global forest/rain ambience plus positional river, flood, cave, tornado and bridge-collapse players. All 41 MP3s are inventoried by filename but have not been auditioned; loudness, loop points, actual content and licences remain unverified.

### Asset provenance and technical verification
- All ZIP names/sizes are inventoried; central directories of selected packages were inspected (chicken, bridges, cave, fence, tree-wind, tree-animate, grass, low-poly trees, Kara and tornado). Most archive contents, rigs, textures and licences remain unverified.
- Blender files remain unopened in Blender. The dog file's compressed binary was not decoded; its source-name string suggests a Sheltie-labelled source, so it is not approved as the white German Shepherd mother. Godot import, scale, orientation, materials and animation playback remain unverified.
- Texture images are embedded in ZIP/GLB payloads; the tornado GLB's embedded metadata identifies CC-BY-4.0 and its author. Licences for the other packages are still unknown. `.gitattributes` has no Git LFS tracking rules.
- Godot was not available for headless import, parse checks, scene execution or physics testing in this environment.

## 4. Changes made during this audit pass\n\n- Added a mother dog and four puppy followers to the forest prologue, using the existing dog asset when imported and distinct fallback coat tones otherwise.\n- Added formation-follow movement and basic separation between puppies.\n- Replaced the flat tinted river material with a time-driven wave shader and four drifting timber pieces to give the flooded crossing visible motion.\n

- Set the desktop renderer target to Godot Forward+ (retaining GL Compatibility as the mobile fallback) to align the project baseline with the requested high-fidelity visual target.
- Added `scripts/audio_director.gd` and registered it as the `AudioDirector` autoload.
- Connected forest ambience and river ambience on forest entry; switches to rain and tornado audio at the storm-front trigger.
- Added a checkpoint-to-spawn mapping in `scripts/game_manager.gd`.
- New Game now resets story flags and checkpoint consistently; Continue now restores the saved checkpoint spawn instead of silently resetting it.
- Removed the unconditional checkpoint reset from forest startup; checkpoint spawns now avoid immediately re-triggering the checkpoint volumes and display the correct chapter context.
- Persisted flower visibility across reloads so a collected flower does not reappear as uncollected.
- Kept Escape input available while paused so it can resume the game.
- Updated the README with the new integrations and added this audit/roadmap document.

## 5. Prioritized development roadmap

### Phase A — Asset forensics and import pipeline
1. Download and open each Blender/GLB/ZIP package; record model dimensions, origins, polygon counts, materials, texture dependencies, skeletons, animation clips and license/attribution.
2. Select the best compatible forest, cave, bridge, rock, grass, human and dog assets. Reject low-poly/PSX assets that conflict with the semi-realistic target.
3. Convert selected assets to tested GLB files, establish consistent scale/orientation, and create reusable Godot scenes with collision and LOD variants.
4. Create an asset manifest with provenance and a clean project folder structure. Keep original archives untouched.

### Phase B — Vertical-slice world rebuild
1. Replace the flat forest blockout with sculpted terrain, authored paths, varied vegetation, rocks, roots, fallen trees, decals and natural clutter.
2. Build a believable village with interiors and environmental storytelling.
3. Build a real river/bridge set piece with animated water material, depth cues, banks, collision and traversal.
4. Build an explorable cave with entrance/exit, layered lighting, rock formations, water/mud details and navigation.
5. Implement a flood sequence with animated water level, current, buoyant/affected props and route changes.
6. Replace the tornado placeholder with a layered particle/mesh/VFX system, wind forces, debris, rain, lightning, thunder and reactive foliage.

### Phase C — Character pipeline
1. Inspect and select a properly rigged German Shepherd model; build a dog animation library and AnimationTree state machine.
2. Create mother dog and four distinct puppies with follow/formation behavior, individual reactions and separation/reunion logic.
3. Add stamina/fatigue, navigation, obstacle avoidance, recovery, interaction and contextual animation.
4. Inspect human packages and integrate only suitable licensed rigged characters; add gang NPC behavior and animation.

### Phase D — Gameplay, narrative and presentation
1. Add interaction prompts, objective tracking, dialogue/cinematic sequencing and persistent story progression.
2. Add dog/player animation-driven movement, footsteps, dog vocalizations and reactive environmental audio.
3. Add camera blocking, controlled transitions, pacing and emotional story beats while preserving the original story.
4. Implement remaining chapters, gang/cave events, storm/flood climax and the symbolic flower ending.

### Phase E — Production and verification
1. Add automated import/validation checks and a reproducible Godot project setup.
2. Test scene startup, save/load, checkpoints, collision, navigation, animation transitions, audio triggers and performance.
3. Profile rendering and memory; add LODs, occlusion, instancing and streaming without downgrading the intended visual target.
4. Resolve all import/runtime errors and document known limitations before calling any milestone complete.

## 6. Verification status

- Repository tree and all text-based Godot source files in the current branch were inspected.
- Binary Blender, GLB, MP3, VDB and ZIP payloads were inventoried by path and size, but their internal contents were not independently verified.
- The code changes in this audit pass have not been run in Godot because the Godot executable is unavailable in the current environment.
- This pass improves persistence and adds audio wiring; it does not claim to deliver the requested final-quality game.


## 7. Expanded world blockout update (2026-12-23)

- Added `scripts/world_expansion_builder.gd` and attached it to the forest prologue scene.
- Added connected region foundations for Pinewood Expanse, Floodplain Valley, Old Quarry, Overgrown Farmland, Riverside Ruins and Storm Ridge, plus connecting trail segments.
- Added a larger shared ground footprint to cover the extended route. Region entry triggers record visited flags and show short location messages.
- This remains one large scene and a procedural blockout. It is not yet region streaming, sculpted terrain, production environment art, or story-gated progression.
- Godot import, parser, collision, bridge/flood physics and runtime tests remain outstanding because Godot and Blender executables are unavailable in this environment.


## 8. Proximity-based region streaming pass (2026-12-23)

- Refactored `scripts/world_expansion_builder.gd` so the six expanded procedural region roots are created only when the player approaches them.
- Region roots unload with `queue_free()` after the player moves beyond a wider distance threshold. The 220 m load / 285 m unload hysteresis reduces repeated load/unload churn near a boundary.
- Connecting trails and the shared ground remain resident; this is a first streaming step, not independent authored region scenes, terrain chunk streaming, or full-world streaming.
- Region discovery now checks the saved `visited_<region_id>` flag, so the introduction message is not replayed after loading a save.
- Source-level checks confirmed the distance thresholds, lazy region factory, unload path and saved visit guard are present. Godot is still unavailable in this environment, so parser/import/runtime, collision and performance tests remain unverified.


## 9. Independent region-scene and heightfield foundation (2026-12-23)

- Added six standalone region resources under `scenes/regions/`: Pinewood Expanse, Floodplain Valley, Old Quarry, Overgrown Farmland, Riverside Ruins and Storm Ridge.
- Added `scripts/world_region.gd`, a reusable region-scene controller. Each scene provides its own biome settings, dimensions, terrain amplitude, palette and deterministic prop count.
- Each instantiated region generates a 64×64 noise-based heightfield mesh with generated triangle-mesh collision, plus biome-specific blockout props and a discovery volume.
- Replaced the streaming manager's inline region factory with explicit `PackedScene` loading. The manager now checks resource existence/type, instantiates the scene, positions it at the region center, and frees it beyond the unload threshold.
- The six regions are now real independent scene files and can be opened/edited separately. Their terrain is still procedural prototype terrain rather than finished professional terrain art. The world still has shared resident ground/trails and needs terrain seam design, biome material blending, authored sculpting, vegetation/rock asset integration and LOD.
- Static source review confirms the six scene paths and loader are present. Godot and Blender executables are not installed in this environment; no import, parser, scene, physics or runtime test has been performed. The generated terrain/collision must be validated in Godot before calling this milestone runtime-verified.


## 10. Water and tornado force-system prototype (2026-12-23)

- The river controller now creates a non-solid `Area3D` water volume, reports entry/exit to the player, exposes a directional current vector and surface height, and includes a manually triggerable gradual flood-rise function.
- The player now has a swimming movement mode with reduced horizontal control, current influence, surface-depth stabilization and Space/Ctrl vertical movement while inside the water volume.
- The storm controller now computes radial/tangential wind falloff and applies forces to `CharacterBody3D` and `RigidBody3D` members of the `wind_reactive` group. The player, mother dog and puppy follower scripts register themselves for this response.
- These are gameplay-system foundations, not a completed realistic flood or tornado set piece. There is no buoyancy solver, water drag model, shoreline/foam simulation, flood-story trigger wiring, dynamic debris rigidbody set, structural damage or foliage deformation yet. The tornado force behavior and swimming collision volume require in-engine tuning and runtime testing.
- Source-level checks confirmed the new methods and group registrations. Godot is still not installed in the environment, so none of these changes have been parser-checked or run.


## 11. Story preservation, playable mother dog and set-piece integration (2026-12-23)

- Reworked the prologue so the **mother dog is the player character**, not an NPC following a generic human capsule. The four puppies now follow the mother directly. The original `dogs/Untitled.blend` is preserved but deliberately not used as her model because its breed/design and rig have not been verified.
- Added a temporary procedural white-dog silhouette for the mother and four separate puppy silhouettes, plus speed-driven leg gait/body bob. This is a playable blockout animation only, not a production skeleton rig or AnimationTree.
- Added dog sprint stamina, jump input, swimming state and camera-relative movement-facing. Puppy followers receive the tornado wind field; region and prologue trees sway through a small wind response component.
- The flood now starts from the `flooded_crossing` story checkpoint, raises the water surface gradually, exposes a current vector to the mother-dog swimming controller, and plays positional river/flood ambience. Saved checkpoints restore the flood state.
- The tornado is story-gated at `storm_front`. The original GLB's embedded glTF metadata was inspected: 3 skins, one 73-channel animation, two embedded PNG textures and CC-BY-4.0 attribution to Jacob Quintana. The controller now attempts to loop the imported animation and plays positional wind audio; wind affects registered actors and vegetation.
- Village houses now have a walkable shell, actual doorway/window openings, contextual hinged doors, simple furnishings and warm interior lights. They remain procedural blockouts; no farmer/visitor/gang NPC has been fabricated from an unverified character archive.
- The cave tunnel floor is split around a physical bridge made from frozen rigid-body planks and rails. Crossing the far-side trigger releases the pieces into physics and plays a positional collapse sound. This is a set-piece prototype, not the final authored cinematic.
- Added `docs/STORY_CANON.md` to protect the confirmed story: white medium-sized German Shepherd mother, father disappears while searching for food, four puppies, farm/chicken/farmer/park visitor/truck/gang/cave bridge/flower, gradual truth reveal, later puppy perspective, red eyes and symbolic flower ending. The complete original scene-by-scene plot was not present in the repository or retrieved context; missing specifics are explicitly marked unrecovered rather than invented.
- Added `docs/ASSET_FORENSICS.md` with repository-wide counts, complete ZIP and MP3 filename inventories, sampled archive contents, tornado GLB metadata/licence, and unresolved asset/rig/licence checks.

## 12. Verification boundary for this pass

- Source-level inspection confirmed the new file references, the six region scene paths, the mother-player/four-puppy spawn path, checkpoint calls for flood/storm, cave bridge rigid-body pieces and the tornado GLB animation lookup.
- The repository currently has 746 files and 782 recursive tree entries. Original binary assets were preserved.
- Godot, Blender, GDScript lint/parser tools and the Zstandard decoder are not installed in this environment. No Godot import, parse, scene launch, animation playback, collision, physics or performance test has been performed. Do not treat these changes as runtime-verified.
