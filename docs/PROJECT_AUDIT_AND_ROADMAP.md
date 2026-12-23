# THE LAST PETAL — Repository Audit & Development Roadmap

Audit target: `ai/the-last-petal-foundation` at commit `beffb012a520c24ec06870362aa89d1eb9c2f1cb`.

## 1. Repository inventory

The recursive Git tree contains 760 entries: 34 directories and 726 files.

| Content | Inventory | Current integration |
|---|---:|---|
| Godot project | 1 `project.godot` | Godot 4 Forward+ renderer target, mobile GL Compatibility fallback and two autoloads |
| Godot scenes | 2 `.tscn` | Main menu and forest prologue; most world nodes are created by scripts |
| GDScript | 8 before this pass | Player, dog, flower, forest, menu, save manager, storm and story triggers; one audio director added in this pass |
| Blender | 14 `.blend` plus 1 backup `.blend1` | Four root assets are referenced by scripts: dog, tree, flower and world |
| GLB | 1 | `other model/tornado_2.glb` is referenced by the storm controller |
| ZIP archives | 38 | Four under `human/`, 34 under `other model/`; not extracted or integrated as Godot scenes |
| Audio | 41 MP3 files | Audio inventory existed but had no in-game playback integration before this pass |
| Simulation caches | 617 VDB files plus one Ember cache | Concentrated in the explosion asset package; not wired into the gameplay scene |
| Loose image textures | 0 in the repository tree | Materials may be embedded in Blender/GLB/ZIP content; not verified |

The inventory establishes filenames, extensions and sizes. It does **not** establish that a Blender model has a usable rig, correct scale, clean topology, PBR textures, or working animation clips. Binary asset contents and their licenses still require inspection in Blender and the original asset documentation.

## 2. What is implemented in code

- Main menu with Begin Journey, Continue and Quit.
- Script-generated forest prologue, basic sky/fog/sun, a flat ground collider, procedural fallback trees, river plane, plank bridge, cave silhouette and distant storm landmark.
- Third-person CharacterBody3D movement, mouse camera, sprint, raycast interaction and pause menu.
- One mother dog that follows the player and four puppy followers using formation offsets and basic separation; all currently share the same imported dog asset when available.
- Interactable flower and story-message triggers.
- ConfigFile save data for story flags and a checkpoint name.
- Tornado asset load attempt, procedural funnel layers and lightning flash.

These are implementation observations from source inspection, **not claims of successful runtime behavior**. No Godot executable or project test result was available during this audit pass.

## 3. Critical gaps and risks

### Visual world
- The forest is currently a small procedural blockout: 42 repeated instances/fallbacks, no authored terrain, no proper biome variation, no village, no detailed paths, no LOD strategy and no verified vegetation wind animation.
- River now has a procedural animated wave shader and drifting timber visuals. It still lacks a true water volume, buoyancy, player-swimming/current physics, shoreline geometry and physically based foam/reflections. The bridge is assembled from box meshes.
- Cave is a dark sphere and two rock forms, not an explorable cave environment.
- Flood is not a gameplay event: there is no water-level controller, current force, dynamic debris or navigation change.
- Storm funnel uses rotating translucent cylinders and a lightning light. There are no verified debris, wind forces, rain particles, tree reactions or storm damage.

### Characters and gameplay
- Player and dog collision bodies currently have primitive fallback geometry. No player character mesh, mother dog, father dog, four puppy characters, gang NPCs, rigs or animation state machines are connected.
- Mother and puppy follow are direct steering, not NavigationAgent3D pathfinding; basic puppy-to-puppy separation is present, but there is no stamina, fatigue, robust obstacle avoidance, commands, individual personality AI or animation blending.
- No village, interiors, combat/stealth, scripted cinematic sequence, dialogue system, facial animation or full ending exists.

### Persistence and audio
- The original forest startup overwrote the saved checkpoint, and Continue always restarted at the default spawn. Fixed in this pass with checkpoint-aware spawning.
- Escape could not reliably resume while the tree was paused because the player node stopped processing input. Fixed by allowing the player node to process input while paused; physics movement still exits early during pause.
- The repository had 41 MP3s but no in-game audio player integration. Added an audio director for forest birds/river ambience and rain/tornado audio at the storm trigger. Audio content, loudness, looping quality and licensing have not been auditioned or verified.

### Asset provenance and technical verification
- ZIP archives remain unopened; rig/animation/texture contents are unknown.
- Blender files are binary and were not opened in Blender in this environment. Godot import results, scale, orientation, material conversion and animation clips remain unverified.
- No loose texture image files or audio metadata manifests were found in the repository tree. Asset license/attribution evidence was not established.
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
- Godot import, parser, collision and runtime tests remain outstanding because the Godot executable is unavailable in this environment.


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
