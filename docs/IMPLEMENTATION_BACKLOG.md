# THE LAST PETAL — Implementation Backlog

**Specification:** THE LAST PETAL — COMPLETE GAME DEVELOPMENT MASTER PROMPT (user supplied 2026-12-23)  
**Branch:** `ai/the-last-petal-foundation`  
**Policy:** A task is not complete because a script or placeholder exists. Mark it complete only after scene integration and Godot runtime verification.

## Story phase progression — opening exploration wiring (source-integrated)

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Family opening can advance to father-missing phase | Source-integrated | `scripts/forest_prologue.gd`: when the active mother explores beyond the opening-home radius (45 m), `GameManager` advances from `FAMILY_OPENING` to `FATHER_MISSING`. |
| Mother-search phase becomes reachable | Source-integrated | Continuing beyond 1.75 × that radius advances to `MOTHER_SEARCH`; this unlocks the existing family-home lock/reveal logic and satisfies the phase prerequisite used by the capture handoff. |
| Pre-change backup | Created | `backups/story_progression/forest_prologue.gd.pre_story_phase_wiring` preserves the previous prologue script. |

**Important boundary:** these distance gates repair the missing ordered phase transitions. They do not implement the father's departure actor, departure animation, scent trail, or a cinematic explaining his disappearance. Those remain incomplete and must be authored from the original story sequence. Trigger distances are provisional gameplay thresholds and need in-engine level-design tuning. No petal milestone IDs or final-arrival coordinates were invented.

## Father actor and departure beat — source-integrated prototype

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Separate father actor in the opening scene | Source-integrated prototype | `scripts/forest_prologue.gd` spawns `FatherDog` separately from the mother and four puppies. |
| Distinct visual identity | Blockout | Reuses the existing dog model/fallback with a warm sable material overlay. This is not a final father-specific rig or model. |
| Physical departure | Source-integrated prototype | `scripts/father_dog.gd` gives the father a short look-back/farewell pause, then moves him through the forest toward a departure waypoint, hides/disables his collision, and emits `departure_completed`. |
| Departure timing | Provisional | The departure becomes eligible after 75 seconds of opening play, when the mother is within 26 m of the family home. Both values are exported for level-design tuning. |
| Ordered phase progression | Source-integrated | `FATHER_MISSING` is entered only after the father completes his departure. The mother-search phase still requires the mother to explore farther into the world. |
| Father's scent clues | Source-integrated prototype | After `FATHER_MISSING`, the existing `scent_marker.tscn` is instantiated along the father's departure path. The mother's existing Q/sniff system can reveal the nearest clue; clue locations/hints are provisional and require in-engine tuning. |
| Backups | Created | `backups/father_departure/forest_prologue.gd.before_father_actor` and `backups/father_departure/forest_prologue.gd.before_father_spawn_wiring`. |

**Not yet complete:** a final father-specific Blender model/rig, verified departure animation, authored farewell interaction/cinematic, scent trail, and an in-engine pacing review. The actor uses the existing shared dog asset and procedural fallback where needed. No new story event has been added beyond the father's departure already specified by the user.

**Verification:** source changes only. Do not mark this as runtime-tested until the Godot 4.3 import and headless startup checks pass and the departure is played in-engine.

## Current milestone: opening farm + reusable encounter prototypes

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Chicken pen in the opening world | Prototype integrated | `scenes/world/forest_prologue.tscn` now includes `FarmActivity`; environment geometry is blockout. |
| Chickens wander and flee | Prototype integrated | `scripts/farm_chicken.gd`; procedural chicken placeholder only, not the rigged chicken GLB. |
| Steal chicken interaction | Prototype integrated | Aim at a nearby chicken and press E; it is attached to the player while carried. |
| Farmer notices theft and chases | Prototype integrated | `scripts/farm_farmer.gd`; blockout human mesh, direct pursuit and return-to-farm state. |
| Farmer/chicken authored rigs and animation | Not complete | Must import/validate suitable assets and author animation states. |
| Farmer voice, shout and polished reactions | Not complete | Audio not yet selected/auditioned; acting and animation need production pass. |
| Farm art and full playable route | Not complete | Current pen/shed/fence are simple geometry; route progression and scene pacing are not yet connected. |

**Verification note:** the farm milestone is source-integrated but not Godot-runtime-verified. Godot/Blender executables are unavailable in the current work environment. Do not call it tested or production-ready.

**Latest code correction:** `scripts/dog_pack_member.gd` no longer references the removed `_left_behind_by_flood` variable. The wind callback now returns while `_family_home_locked` is true, preventing storm forces from displacing puppies from the family home. Source inspection only; no Godot parser or runtime test has been run.

## Input and on-screen HUD milestone

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| More than one visible action key | Prototype integrated | `scripts/player_controller.gd` displays movement, camera, sprint, jump/swim, interaction and pause keycaps. |
| Context-sensitive interaction prompt | Prototype integrated | A centered `E` keycap and action label appear when the camera targets an interactable. Chicken shows `STEAL CHICKEN`; no longer relies on a proximity message saying only “press E”. |
| Controls help visibility | Prototype integrated | F1 toggles the on-screen controls card; F2 releases/captures the mouse so the on-screen action buttons can be clicked. |
| Bark / drink / play / sniff / sit | Prototype integrated | B/R/P/Q/C keyboard bindings plus five styled clickable HUD buttons. Bark startles nearby farm chickens; drink is gated to the river; play triggers nearby puppy hop reactions; sniff reveals a nearby authored scent marker when one is placed; sit plays a short rest pose. |
| Polished HUD and pause buttons | Prototype integrated | Dark translucent rounded panels, muted gold borders, clear keycaps, redesigned stamina bar and hover/pressed pause-button states. |
| Runtime/UI scaling and accessibility | Not verified | Needs Godot runtime checks at multiple resolutions, UI scale options, remapping, controller support and accessibility review. |

**Visual quality boundary:** this is a styled functional HUD prototype using Godot theme controls, not final UI art or a complete controller/mobile interface.

## Modular character handoff

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Dedicated CharacterSwitching module | Source-integrated | `scripts/character_switching.gd` now owns the mother-to-witness-puppy control-group transfer, puppy camera/controller creation, short fade, and post-handoff flower-countdown start. `scripts/forest_prologue.gd` retains story validation and delegates the handoff to this reusable module. The mother chapter still cannot start the countdown. Godot runtime verification remains outstanding. |


## Reusable human perception module

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Shared HumanAI perception component | Source-integrated | `scripts/human_ai.gd` owns hostile-human player detection with configurable radius and target acquired/lost signals. `scripts/human_encounter_actor.gd` delegates hostile proximity detection to it; profile-specific chase and warning-stone response remain on the encounter actor. Farmer-specific story AI remains separate. Runtime collision and multi-resolution performance checks remain outstanding. |


## Reusable animal perception module

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Shared AnimalAI perception component | Source-integrated | `scripts/animal_ai.gd` owns configurable Area3D sensing, actor-group filtering, enter/exit signals and a tracked-actor list. `scripts/farm_chicken.gd` now uses it to detect the player and trigger its existing flee behaviour instead of scanning the SceneTree for the player every physics frame. Chicken reactions, navigation around obstacles, species-specific behaviour and Godot runtime validation remain outstanding. |


## Shared third-person camera module

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Reusable CameraController | Source-integrated | `scripts/camera_controller.gd` owns mouse-look yaw/pitch and can be enabled/disabled during character handoff. Both playable dog controllers delegate mouse-look to it; the puppy camera controller remains inactive until the handoff completes. Camera follow smoothing, collision avoidance, cinematic framing and runtime tuning remain outstanding. |


## Shared interaction module

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Reusable InteractionController | Source-integrated | `scripts/interaction_controller.gd` owns the shared camera raycast, interactable validation, action dispatch and contextual label. Both `player_controller.gd` and `puppy_player_controller.gd` delegate interaction to it; the puppy now also supports the shared E interaction action. Runtime collision/UI testing remains outstanding. |


## Reusable encounter prototypes

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Park visitor actor foundation | Prototype integrated | `scenes/characters/park_visitor.tscn` uses configurable neutral human AI. Not placed in the world; exact position and interaction await the original chronology. |
| Gang member actor foundation | Prototype integrated | `scenes/characters/gang_member.tscn` uses hostile detection/chase and a non-graphic warning-stone impulse. No final gang group, dialogue, capture sequence or story placement. |
| Reusable human behaviour | Prototype integrated | `scripts/human_encounter_actor.gd` supports friendly/neutral/hostile profiles and basic patrol/chase. No navigation mesh, authored animation, perception sophistication or production reactions yet. |
| Truck prop | Prototype integrated | `scenes/props/truck_blockout.tscn` and `scripts/truck_blockout.gd` create a parked blockout vehicle. Not drivable, not final art, and not placed in a story scene. |
| Encounter projectile | Prototype integrated | `scripts/thrown_stone.gd` applies a brief movement impulse only; it does not damage or injure the dog. Needs runtime collision tuning. |

**Narrative constraint:** these are reusable technical building blocks only. They do not define when or where the visitor, truck or gang appear. Placement, number of gang members, exact reactions and capture staging must follow the user's original story document.

## Twelve-petal milestone integrity — source implementation

The flower countdown now accepts only one-petal advances carrying a non-empty, unique authored milestone ID. IDs are persisted alongside the petal count; re-entering the same trigger or reloading a save cannot consume that milestone twice. Anonymous legacy progress calls and multi-petal jumps are rejected. Existing saves retain their already-lost petal count; because older saves did not record event IDs, their historical milestone identities cannot be reconstructed.

No twelve-event puppy chronology has been invented. The master prompt establishes the flower metaphor and the requirement for twelve meaningful events, but does not enumerate twelve puppy-chapter beats. Therefore, scene authors must leave `flower_milestone_id` blank until each corresponding event is confirmed against the original story source. The flower can remain at its current count until the user supplies or confirms the missing event mapping.

Godot runtime validation remains outstanding.

## Remaining story and gameplay work

| System | Status | Required completion |
|---|---|---|
| Family opening | Partial — puppy AI and story-state foundation | Four separate puppy actors have autonomous follow/explore/rest/play states, per-instance timing, bounded wander, pack separation, wind response and mother catch-up. Once the mother-search phase begins, the puppies are locked at the original family home and hidden until her return; their wind-force callback now respects that home lock. Removed a stale reference to the deleted flood-separation flag in `scripts/dog_pack_member.gd`, which otherwise risked a GDScript parse/runtime failure. Procedural blockout gait and ordered story-state persistence remain prototypes. Still no verified father actor/model, authored family intro, individual puppy personalities, rigged animation, navigation/pathfinding or runtime verification. |
| Father departure | Missing in current GitHub branch | Integrate the user-approved departure beat and persistent story state. Do not invent exact farewell choreography. |
| Search for father | Reusable clue + ordered-sequence authoring prototype | `scripts/scent_marker.gd` now exposes a one-time `scent_discovered` signal, availability gating and reset support. `scripts/scent_trail_sequence.gd` accepts an ordered list of existing marker NodePaths, enables only the first clue, and unlocks the next clue only after the current one is sniffed. This is a reusable authoring tool, not a placed father-search route: no marker positions, hints or story order have been invented. It still needs scene wiring and Godot runtime verification. |
| Park visitor | Missing | Distinct park environment, visitor character, authored rig/animation and interaction sequence. |
| Truck and gang route | Missing | Authored truck asset, route, gang NPCs, clues, staging and capture sequence consistent with the master prompt. |
| Human encounter AI | Missing | Friendly/neutral/hostile profiles, shouting, chasing, stone throws, blocking, escape and reaction states. |
| Other dog AI | Missing | Friendly/curious/nervous/territorial/aggressive profiles, chase/attack/escape, non-graphic injury consequences. |
| Persistent mother exhaustion | Partial | Connect stamina, injuries, gait, breathing, recovery/rest and story-wide accumulated fatigue. |
| Flood gameplay | Route-integrated prototype — runtime unverified | Flood river moved to the Floodplain Valley around z=-292, with a streamed approach trigger. The mother alone enters the flood; all four puppies are already locked to the original family home and are not spawned at the riverbank. Existing water Area3D/current/swimming/rise remains a prototype. Still add authored mother downstream-carry and wake-up transition, playable return route toward the puppies, stronger current interaction, obstacle interaction, physical debris, buoyancy, water drag, splashes/foam and Godot runtime verification. |
| Tornado gameplay | Route-integrated approach prototype — runtime unverified | Storm Ridge is streamed around z=-1240, well beyond the cave; the trigger begins a gradual 18-second ramp from a 145 m approach radius, with 95 m wind influence. Storm audio starts with the encounter. Existing small collision-enabled debris remains prototype content. Still needs authored vehicle/tree destruction, route-aware blockages and alternate paths, shelter/avoidance gameplay, environmental persistence and Godot runtime tests. |
| Cave and internal bridge | Route-integrated traversal prototype — runtime unverified | `scenes/regions/cave_passage.tscn` is streamed at z=-720, after the flood and a broad recovery traverse, and before a broad exterior wilderness traverse and the tornado at z=-1240. The cave remains one connected interior with falling rocks and its wooden bridge inside; the bridge releases planks progressively after the player reaches the far ledge. Still needs Godot runtime/collision testing, authored semi-realistic rock/wood assets, real rope/support physics, camera/audio/animation polish and source-faithful choreography. This remains a blockout prototype, not final art. |
| Character rigs and animation | Missing/partial | Verify the mother model is a white female German Shepherd; build/retarget skeleton rigs, AnimationTree/state blends, canine gait, interactions, fatigue and puppy-specific animation. Father/puppy models need distinct readable appearances. |
| Character switching | Capture handoff hook integrated; scene wiring pending | The mother switches only after the authored gang-capture cinematic calls `complete_capture()`. The configured witness puppy remains at its established family-home/hiding position, while the other three puppies remain at home; the handoff advances into the puppy chapter only from `MOTHER_SEARCH`. The forest scene then transfers camera/input to that puppy and starts the flower countdown. The gang capture scene/animation must still call this hook at the correct story moment. Runtime unverified. |
| Puppy journey | Partial — capture-gated control and traversal prototype | Added `scripts/puppy_player_controller.gd`; after the mother is captured, the configured witness puppy receives camera/input control. Puppy can use the shared authored scent-marker API with Q and the flood Area3D water callback is forwarded to its controller. Still needs the actual gang-capture scene/animation hookup, runtime validation, authored puppy identity, puppy-scale traversal, clue/obstacle gameplay, navigation and story progression. |
| Flower countdown / petal progression | Event-driven prototype integrated | Countdown permission remains locked until `PUPPY_JOURNEY`; start is persisted once after handoff. `scripts/flower_progress.gd` renders falling petals from saved progress. `GameManager.advance_flower_progress()` only accepts progress after the puppy phase and countdown start. Authored `StoryTrigger` nodes can award configurable progress steps. The six-petal visual default is a replaceable art placeholder, not confirmed story canon. No wall-clock timer or story milestone triggers have been authored yet; exact petal count, sequence and ending trigger remain source-dependent. |
| Music progression | Partial — ambience transitions integrated | `scripts/audio_director.gd` now layers the existing forest-bird and storm-rain loops on separate buses with smooth volume transitions. The 41 MP3 files still require actual audition, content classification, licence/loop-point/level checks, positional 3D placement and authored story/petal cues. |
| Final discovery and ending | Final-reveal controller added; scene hookup pending | The puppy arrives too late and witnesses the gang beheading his mother. This is the explicit cause of the gradual red-eye transformation. Stage it non-graphically with a silhouette/off-screen action, sound and puppy reaction; no gore. `scripts/final_reveal_sequence.gd` waits for both the final-petal animation and an authored too-late arrival call before playing the reveal. The actual ending scene still needs authored silhouette/camera/audio references and end-to-end testing. |hic, source-faithful cinematic; red-eye transformation; no successful rescue; sequel ambiguity. Do not invent exact physical clues or final staging. |
| World scale and art direction | Partial | Six region blockouts exist; replace procedural placeholders with connected, authored environments, terrain chunking/LOD, props, vegetation, weather and lighting. |
| Save/checkpoint/story progression | Partial | Expand versioned save schema to cover chapter, character, flower/petal state, fatigue/injury and objective flags. |
| Accessibility and controls | Partial — HUD prototype integrated | Added a styled on-screen control card (WASD, mouse, Shift, Space, Ctrl, E, Esc, B/R/P/Q/C), F1 show/hide, F2 mouse/UI click mode, a contextual target prompt, five dog-action buttons, a redesigned stamina panel and styled pause buttons. Still needs remappable bindings, scalable UI/accessibility options, subtitles/visual cues, controller support and Godot runtime verification. |

## Asset and quality gates

1. Inspect the original Blender and ZIP assets without overwriting the source files.
2. Confirm the mother model is a white female German Shepherd, not merely a dog-shaped rig.
3. Verify skeleton hierarchy, skin weights, scale/orientation, materials and animation clips in Blender/Godot.
4. Verify the chicken, farmer, visitor, gang and truck assets and their licences before integrating them as final assets.
5. Audition every MP3/OGG asset; document what it contains, quality, loop points, loudness and licence.
6. Add import validation, scene smoke tests, gameplay tests and an end-to-end playthrough.
7. Profile performance, collisions, navigation, physics and memory on the target hardware.

## Completion rule

- **Prototype integrated:** source code and scene wiring exist; runtime still unverified.
- **Runtime verified:** opened and tested in the target Godot 4 version; no relevant errors; expected interactions work.
- **Production ready:** final authored art/animation/audio, tested gameplay, performance and licence checks are complete.

Do not remove these distinctions from the PR or README. The PR must remain Draft until the project has been run, tested and reviewed end-to-end.


## Latest implementation increment — explicit tragic reveal and red-eye cause

- Locked the user's clarification into `STORY_CANON.md` and `STORY_BIBLE.md`: the puppy's eyes turn red because he arrives too late and witnesses the gang beheading his mother. This is the explicit emotional cause, not an unexplained supernatural colour change.
- The reveal must be non-graphic: silhouette/off-screen action, restrained sound, camera framing and the puppy's reaction. The mother is not rescued.
- Named the procedural puppy eye meshes `EyeLeft` and `EyeRight` so the final sequence can target them reliably. Added a final reveal controller that waits for both the final petal animation and the authored arrival-too-late trigger before revealing the fate and gradually turning the eyes red.
- Scene-specific silhouette, camera and audio assets still need authoring and wiring; source-only until Godot runtime validation.

## Latest implementation increment — final-petal completion hooks

- Added `GameManager.flower_progress_completed`, emitted exactly once when the twelfth confirmed milestone is recorded; the completion flag is persisted and restored for save compatibility.
- Added `FlowerProgress.final_petal_fallen`, emitted after the twelfth petal's fall animation completes (or deferred on load when a save already contains all twelve petals). This separates gameplay milestone completion from the final visual beat so an authored ending can wait for the flower animation without inventing story events.
- These are integration hooks only: no unapproved petal-to-chapter mapping, ending choreography, or successful rescue has been added. Godot runtime/parser verification remains pending.

## Latest implementation increment — puppy traversal + flower milestones

- Puppy chapter: Q now invokes the existing scent-marker system, reveals nearby authored markers, and reports their authored hint plus relative direction/distance. No clue marker has been placed and no father-search route has been invented.
- Puppy chapter: the selected puppy now implements the same water-state contract used by the flood Area3D, including current-aware horizontal swimming and surface-depth control. This is a controller prototype, not a final swimming animation.
- Flower: the flower root now hosts `scripts/flower_progress.gd`, which creates configurable visual petal instances and animates each configured milestone as a fall.
- Persistence: GameManager save version is now 3 and stores the flower progress count. The count is only advanced after the puppy phase and after the one-time countdown-start flag is set.
- Story authoring: `StoryTrigger.flower_progress_steps` defaults to zero. A story author can assign a step to a confirmed milestone trigger later; existing triggers were not assigned guessed chronology.
- Unconfirmed detail: the visual flower defaults to six petals only as an editable placeholder. The original story's exact petal count and milestone order remain unconfirmed.

**Runtime status:** these changes are committed to the development branch but not Godot-runtime-tested. No Godot executable is available in this environment. The PR remains Draft.

- Audio increment: the forest bird ambience and storm rain now crossfade on separate players instead of replacing one another abruptly. This is limited to two existing ambience assets; it is not a complete soundscape and the audio files have not been auditioned here.

- Integration correction: the flood Area3D calls `set_water_state()` on the player CharacterBody3D, not on child nodes. Added an explicit forwarding method to the puppy's `dog_pack_member.gd` body script so the playable controller receives enter/exit callbacks. This wiring is source-reviewed but still awaits Godot runtime testing.

- Canine motion increment: the procedural blockout now uses articulated leg pivot nodes, stamina-aware fatigue posture and puppy stamina exposure. This improves the placeholder motion but is **not** a skeleton rig, skin-weighted mesh, AnimationTree, or final German Shepherd animation set.

## Latest implementation increment — streamed terrain consistency

- Region terrain vertices and procedural prop placement now share one deterministic height function, including the same detail-noise contribution and biome-specific shaping for floodplain, quarry, farmland and ridge regions.
- The region's FastNoiseLite instance is configured once and reused instead of being recreated for each prop-height query.
- This fixes a source-level mismatch that could leave trees, rocks, crop rows and farmstead props floating above or intersecting the generated terrain in some biomes.
- Verification boundary: source-reviewed only. Godot import, scene execution, terrain collision and visual placement still require runtime testing; this is not a finished terrain-art pass.


## Latest implementation increment — ordered scent-trail authoring

- `scripts/scent_marker.gd` now supports availability gating, one-time discovery signalling, and a reset method. Unavailable markers are removed from the player's scent-search group, so the player cannot detect a later clue before the current one is completed.
- `scripts/scent_trail_sequence.gd` provides an optional ordered sequence controller. An author supplies NodePaths to existing scent markers in story-confirmed order; the controller enables the first marker and unlocks the next only when the current marker emits its first discovery signal.
- The sequence can be reset for replay/testing and emits progress/completion signals for later objective/UI wiring.
- No marker locations, clue text, father-search events, branch choices or chronology were authored. The system remains reusable and deliberately unplaced until the original story source confirms those details.
- Verification boundary: source-reviewed only. The Godot parser, signal binding, NodePath setup, save persistence and in-game progression still require runtime tests; this is not a completed father-search chapter.


## Latest implementation increment — streamed prop collision

- Procedural trees in streamed regions and the forest fallback trees are now StaticBody3D obstacles with capsule collision around the trunk; the visual trunk/canopy remain attached to the same body.
- Procedural rocks now use a StaticBody3D with a sphere collision shape, matching the visual rock's scaled placement.
- Farmland crop rows now use StaticBody3D box collision so they are no longer purely decorative, non-physical meshes.
- This improves physical consistency during dog traversal, but it does not add navigation/pathfinding, breakable vegetation, final art, or authored obstacle interactions.
- Verification boundary: source-level edit and structural checks only. Godot parsing, collision shape behavior, dog traversal and performance still require runtime testing; this is not runtime-verified.


## Latest implementation increment — water-volume exit ownership

- Puppy swimming now records the exact water volume that activated it and only clears swimming when that same volume reports an exit.
- Flood water exit callbacks pass their own Area3D identity to the player controller; a delayed exit from an older/overlapping volume can no longer cancel a newer active water state.
- Added an instance-validity guard before the controller modifies the player group, avoiding a null-actor access during setup/teardown edge cases.
- This is a defensive state-management fix only; it does not expand the water simulation, add buoyancy/underwater camera behavior, or constitute final swimming gameplay.
- Verification boundary: source-reviewed and structural checks only. Godot parsing, overlapping Area3D behavior and in-game swimming still require runtime tests; not runtime-verified.

## Latest implementation increment — cave bridge collapse lifecycle guard

- Source review confirmed that `world_detail_builder.gd` creates the bridge under `CaveSuspensionBridge`, assigns `cave_bridge_collapse.gd`, and gives its plank/rail RigidBody3D children collision shapes plus the `cave_bridge_piece` group.
- The far-side trigger is a child of that bridge and filters for the active `player` group; the current mother/puppy handoff maintains that group on the controlled actor.
- Added a post-delay scene-lifecycle check so a scene transition/removal during the collapse delay cannot continue iterating the freed bridge.
- Collapse now ignores queued-for-deletion pieces and reports a warning if no direct-child rigid pieces were released, making a broken scene/group hookup diagnosable instead of silently appearing to work.
- This does not change the authored trigger location, story beat, collapse timing, or placeholder bridge construction.
- Verification boundary: source-reviewed only. Godot physics, trigger overlap, body release, audio playback and scene transitions still require runtime testing.


## Latest implementation increment — mother water-volume ownership

- The mother dog's `player_controller.gd` now records the exact water surface that entered swimming state.
- An exit callback only clears swimming when it comes from that same water surface; a stale/overlapping volume exit cannot cancel a newer swim state.
- Added the same explicit `clear_water_state(water_surface)` contract used by the puppy controller, so both playable characters follow the flood Area3D's source-identity protocol.
- No swimming movement, current strength, flood timing or story sequence was changed.
- Verification boundary: source-reviewed only. Godot parser, overlapping-volume physics callbacks and in-game swimming for both characters still require runtime testing.


## User-confirmed production gap register — keep open

The following items were explicitly reaffirmed by the user on 2026-12-23. They are production requirements, not optional polish. Do not close them because a placeholder, procedural mesh, prototype script or untested scene exists.

| Area | Current status | Required work before completion |
|---|---|---|
| Mother, father and puppy dog models | Placeholder / procedural | Inspect source assets; confirm breed/appearance; finish authored canine meshes, materials, skeletons, skin weights and distinct family identities. |
| Canine animation | Incomplete procedural blockout | Rig and author full locomotion, turn, stop, jump, swim, rest, play, sniff, bark, drink, fatigue, reactions and transitions; validate in AnimationTree. |
| Human, farmer and gang characters | Blockout / prototype | Final human assets, rigs, facial/body acting, locomotion, reactions, AI states and source-faithful encounter staging. |
| Homes, village and buildings | Blockout | Authored architecture, interiors/exteriors, traversable layouts, materials, props, lighting and connected routes. |
| Trees, grass and natural environment | Procedural / partial | Final vegetation and ground assets, density/variation, terrain blending, wind response, LOD and performance pass. |
| Flood and tornado | Prototype systems | Test physics and player interactions; add authored traversal/avoidance, buoyancy/drag, debris collisions, environmental destruction and recovery transitions. |
| Character voices and dialogue | Incomplete | Source-faithful dialogue/acting, voice selection/recording, subtitles, spatial mix and timing. Do not invent missing canon dialogue. |
| Music and sound effects | Unauditioned asset library + partial ambience | Listen to and classify all candidate files; verify licence, edit/loop points, loudness, mix, spatial placement and event cues. |
| Story-to-scene integration | Incomplete | Recover the original full story source and map its confirmed beats to scenes, triggers, objectives and checkpoints; mark unknown details UNRECOVERED. |
| Flower / petal count and order | 12-petal visual system implemented; milestone order pending | The count is now 12. Cinematic falling visuals and four-stage danger music are integrated. The exact twelve story-event assignments remain intentionally un-authored until confirmed from the original story source. |
| Scent system | Reusable system, no authored route | Place only story-confirmed scent markers, clues and ordered trail; connect discovery to objectives and persistence. |

Additional open requirements remain: large connected world scale; mother fatigue/injury continuity; dog and human AI depth; park/truck/gang route; cave traversal and bridge gameplay; save/checkpoint coverage; accessibility/controller support; final discovery/ending; asset licensing; runtime, performance and end-to-end QA.

## Latest implementation increment — puppy water-exit forwarding

- The flood Area3D calls water callbacks on the puppy's CharacterBody3D. That body already forwarded water entry to the child puppy controller, but it did not forward the newer source-specific `clear_water_state(water_surface)` exit callback.
- As a result, after the puppy handoff, leaving the active water volume could leave the child controller stuck in swimming state even though the body had left the Area3D.
- Added source-aware exit forwarding from `dog_pack_member.gd` to `PuppyPlayerController.clear_water_state()`.
- Added a matching source reference for the fallback body-level swimming group state, so stale exits cannot clear a different active volume.
- This closes a concrete callback-wiring gap; it does not make swimming production-ready or add buoyancy, water drag, splashes or final animation.
- Verification boundary: source-reviewed only. Godot parsing and actual Area3D enter/exit behaviour still require runtime tests.


## Latest implementation increment — tornado storm shutdown lifecycle

- Added an explicit `stop_storm()` API. It disables wind-force propagation, clears the lightning timer/flash state, switches the flash light off immediately and stops the tornado wind audio.
- Starting a storm resets its lightning elapsed/flash timers. The wind-audio setup is now idempotent: repeated start/stop cycles reuse the existing player instead of adding duplicate AudioStreamPlayer3D nodes.
- If the scene is configured with `active = true` before entering the tree, the wind audio is also initialized on ready. Missing wind audio now emits a warning rather than failing silently.
- This adds lifecycle control only. It does not add storm-route scripting, shelter gameplay, debris destruction, structural damage, or prove that the tornado asset/animation/audio imports correctly.
- Verification boundary: source-reviewed only. Godot parsing, audio playback, repeated start/stop cycles, wind-force response and lightning presentation still require runtime tests.


## Latest implementation increment — tornado gusts and canine wind-drift limits

- Tornado wind now has a configurable time-and-distance gust envelope, so force is not perfectly constant across the storm field.
- Mother, directly controlled puppy and companion puppies now cap accumulated horizontal wind drift; vertical wind drift is also bounded. This prevents unbounded velocity accumulation in the temporary CharacterBody-based controllers while retaining visible wind influence.
- This is a gameplay/force-stability improvement, not a realistic tornado simulation or final visual pass. The tornado funnel, atmospheric debris, rain/cloud layers, tree/prop breakage, shelter interaction and authored storm sequence remain open production work.
- `storm_ridge.tscn` now instantiates the tornado controller and a distant-approach trigger. The user-approved broad order is flood → cave/bridge → tornado, with substantial playable traversal between them. The exact choreography and final art remain incomplete.
- The requested idea of the player literally stopping a tornado is not part of the recovered story canon. No player interaction or scene to stop it has been implemented. A realistic playable sequence should focus on surviving/escaping/seeking shelter and letting the storm pass unless the original story explicitly establishes another mechanism.
- Verification boundary: source-reviewed only. Godot parsing, physics tuning, wind response, visual quality and scene integration require runtime testing and authored VFX/asset work.


## Latest implementation increment — natural storm rain and airborne debris

- `scripts/storm_controller.gd` now creates a reusable rain particle emitter and a separate windblown debris emitter when the storm controller is initialized.
- Both emitters follow the storm's active lifecycle: they emit when `start_storm()` activates the event and stop emitting when `stop_storm()` is called. This does **not** mean the player can stop a tornado; `stop_storm()` remains a technical lifecycle method for scene/system control only.
- The debris emitter rotates its emission direction over time to suggest changing wind direction around the funnel; the particle motion remains a visual approximation, not a fluid/airflow simulation.
- `scenes/regions/storm_ridge.tscn` still does not instantiate this controller. The VFX are reusable code, not yet visible in a playable story scene.
- The VFX are deliberately authored as reusable environmental effects. No story location, shelter, route, or event order has been invented or wired into a level.
- **Quality boundary:** these are first-pass procedural particle effects, not final natural-disaster simulation. They do not yet provide volumetric storm clouds, convincing funnel interaction, surface wetness, tree/structure breakage, collision-aware debris, shelter gameplay, or cinematic lighting. Tune density, scale, wind direction, and performance in Godot before treating the effects as approved.
- **Narrative canon:** all four puppies stay at the original family home throughout the mother's search. The mother faces the flood alone and wakes elsewhere; there is no flood separation or post-flood reunion. They reappear only as she returns near home, immediately before the gang capture.
- **Verification:** source changes only. Godot runtime, particle rendering, GPU/CPU cost, and scene integration have not been tested in this environment.


## Latest implementation increment — staged tornado response and collision debris

- `scripts/storm_controller.gd` now has a configurable ramp-up period. Wind forces, funnel rotation, rain/debris particle speed and tornado audio volume increase over the ramp instead of jumping immediately to full intensity. A separate monotonic storm clock keeps the ramp and gust phase stable when the lightning flash timer resets.
- Added a small reusable pool of collision-enabled `RigidBody3D` debris fragments: wooden planks, metal-like panels, stone chunks and log-shaped pieces. They remain frozen until the storm starts, then receive an initial inward/tangential/upward impulse and continue responding to the wind field and gravity. They can settle as persistent physical obstacles in the local storm area.
- High-speed debris impacts can produce a short, non-graphic dust burst. This is an impact cue, not an explosion or fire system.
- `wind_reactive_prop.gd` now has a stronger/slower canopy response. In `world_region.gd` and the fallback forest trees in `forest_prologue.gd`, the response node is attached to the crown so the canopy sways without rotating the entire trunk collision body.
- Mother and directly controlled puppy controllers now add subtle camera roll/shake from wind force. This is a lightweight camera cue, not a full cinematic camera-shake/trauma system.
- **Not implemented yet:** authored whole-car/vehicle lift and throw, full falling tree trunks and branch breakage, route-aware debris placement, explicit alternate-route/pathfinding logic, persistent damage states for all world props, fire/explosion sequences, cinematic audio events and authored camera beats. These need actual vehicle/tree/prop assets and story-approved scene triggers; do not spawn arbitrary explosions or claim the road reroutes automatically.
- **Scene integration boundary:** the storm controller remains reusable code and is still not instantiated by `scenes/regions/storm_ridge.tscn`. No unverified story location or chronology has been assigned.
- **Narrative invariant:** the four puppies remain at their original family home throughout the mother's journey. The mother faces the flood alone, wakes elsewhere and continues her return. There is no flood separation or post-flood reunion.
- **Verification:** source-reviewed checks only. Godot parsing, rigid-body contacts, particle rendering, camera response, performance and actual playable rerouting have not been runtime-tested in this environment. The debris shapes are prototype fragments, not final vehicle/tree assets.


## Semi-realistic production acceptance standard — 2026-12-23

- Added `docs/SEMI_REALISTIC_PRODUCTION_STANDARD.md` as the visual and technical acceptance gate for final assets.
- The quality references are The Last of Us Part II and Resident Evil 4 Remake for fidelity only; the game's identity, characters, environments and assets must remain original.
- The requirement applies to the entire connected world, not only the mother dog: puppies, father, humans, buildings, vegetation, terrain, props, weather, destruction, lighting, animation and audio must meet one coherent semi-realistic standard.
- Procedural meshes, blockout houses, unverified Blender imports and untested effects remain prototype-only. They cannot be marked complete because they exist or render.
- This commit records the user's reaffirmed quality bar. It does not itself replace any placeholder asset, create rigs/animations, integrate new licensed models or constitute Godot runtime verification.


## Storm Ridge scene integration — 2026-12-23

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Storm controller instantiated in streamed Storm Ridge | Source-integrated | `scenes/regions/storm_ridge.tscn` now owns a `StormController` node using `scripts/storm_controller.gd`; the controller is part of the actual region scene rather than an unattached script. |
| Player-triggered storm start | Source-integrated | `scripts/storm_ridge_encounter.gd` is attached to an Area3D encounter volume (62 m radius); it starts the sibling controller when the active player enters. |
| Gradual storm ramp | Configured, runtime unverified | Ridge controller uses an 18-second ramp-up, 145 m approach trigger and 95 m wind radius. Existing controller handles wind, tornado asset animation, rain/debris particles, physical debris, lightning and 3D wind audio. |
| Runtime validation | Not complete | Godot executable is unavailable in this environment. Verify scene import, Area3D overlap, tornado GLB animation, physics, audio and streamed-region unload/reload in Godot 4.3. Check that the trigger does not retrigger unexpectedly after region reload and that storm-state persistence matches the intended story checkpoint. |

**Important:** This integration fixes the previous missing scene attachment, but does not create final-quality vehicle/tree destruction, route blockages, shelter gameplay or authored alternate paths. Those remain separate tasks. It is source-integrated, not runtime-tested or production-complete.


## User-approved route spacing — flood, cave and tornado

- Moved the river/flood encounter from the opening family area to Floodplain Valley (around z=-292) and added a streamed approach trigger.
- The mother-search phase locks all four puppies at the original family home and hides them while she is away. They are revealed only after she has left the family area and later returns within its reveal radius. No flood trigger records puppy positions.
- Added two wide traversal regions: `post_flood_recovery` around z=-470 and `cave_exit_wilderness` around z=-965.
- Integrated the cave passage around z=-720. The cave's wooden bridge remains inside the cave and the cave scene is loaded as a streamed region.
- Moved Storm Ridge to around z=-1240. The tornado now begins from a 145 m distant approach with an 18-second ramp and 95 m wind influence.
- Approximate straight-line centre spacing: flood-to-cave 428 m; cave-to-tornado 520 m. The main trail bends and optional branches make the playable distance longer.
- Removed calls that spawned the old cave placeholder and a distant tornado beside the opening river.
- Runtime verification is still required in Godot 4.3. These regions are gameplay/layout blockouts, not final semi-realistic AAA assets.


## User-confirmed reunion and capture implementation — 2026-12-23

- Canonical staging is now explicit: after the mother's long return, she and all four puppies see and recognise one another. As she gets close, the gang captures her; one puppy follows her as she is taken, and the camera moves to that puppy.
- `scripts/dog_pack_member.gd` now supports a persistent family-home lock; the lock is released only for the selected witness puppy after the capture cinematic.
- `scripts/story_trigger.gd` no longer exposes a flood-separation or reunion switch. The family-home reveal is driven by the mother's departure/return distance gate.
- `scripts/mother_capture_sequence.gd` provides `complete_capture()` for the end of the capture cinematic. It is attached as `MotherCaptureSequence` under `scenes/characters/gang_member.tscn`; `human_encounter_actor.gd` exposes `complete_mother_capture()` for an authored animation/event to call after restraint. It keeps all four puppies at the family location and requests the capture-gated player/camera handoff; the witness does not follow the captured mother.
- `scripts/forest_prologue.gd` now exposes `begin_puppy_journey_after_capture()`; it only advances from `MOTHER_SEARCH`, so the puppy chapter and rose countdown cannot begin during the mother's journey.
- **Still not scene-complete:** no gang-capture scene or authored return/reunion trigger was found in the current branch search. The new hooks must be attached to the correct source-confirmed world locations and capture animation; no locations or gang choreography were invented.
- **Runtime status:** source-reviewed only. Godot is unavailable in the current environment; no parser, import or playthrough test has been run.

## Capture handoff reliability pass — 2026-12-23

- The capture callback now validates the mother, current story phase, scene handoff entry point and configured witness puppy before changing the story state.
- The story phase/camera/player handoff is attempted before applying the final companion states. If the phase gate rejects the transition, the puppies and mother are not partially reconfigured.
- The scene entry point now verifies that the puppy array and selected puppy/controller are ready before advancing from `MOTHER_SEARCH` to `PUPPY_JOURNEY`.
- The capture callback is idempotent after a successful handoff, preventing a repeated animation event from replaying the transfer.
- After the camera/player switch, only the selected witness puppy is released from the family-home lock and becomes playable. The other three puppies remain at the original family home.
- The default witness number remains a configurable implementation placeholder, not a user-confirmed story fact.
- **Still not scene-complete:** the reunion trigger and the gang's authored restraint animation/event are not placed/wired to a confirmed story location. Do not invent either. The callback must be invoked only once the mother is visibly restrained.
- **Verification:** source review and text-level structural checks only. Godot parsing, animation event delivery, camera transition, AI movement and end-to-end playthrough remain untested because Godot runtime is unavailable.

- The hostile gang actor now enters a stationary post-capture state only if the capture callback successfully advances the story to `PUPPY_JOURNEY`. It no longer continues chasing/throwing after the handoff. This is an AI state guard, not a capture animation or restraint implementation.

## Latest implementation increment — cinematic puppy handoff fade

- Replaced the immediate visible camera cut at the mother-to-puppy handoff with a short full-screen fade to black, camera activation, then fade back in.
- The puppy is assigned player input before the fade, but the flower countdown flag is now recorded only after the puppy camera is made current. This keeps the countdown behind the actual player/camera transition rather than firing at the start of the mother-capture callback.
- The fade is technical presentation only: it does not add a new story event, movement sequence, dialogue, capture choreography or a new petal milestone.
- The handoff has an in-progress guard to prevent duplicate transition overlays.
- **Status:** source-integrated into the existing forest_prologue.tscn runtime path through scripts/forest_prologue.gd. Godot parser, tween property path, viewport fade, camera activation, input ownership, save persistence and reload behaviour remain runtime-unverified.
- Follow-up handoff safety: the puppy controller now remains input-inactive during the fade and is explicitly enabled only after its camera becomes current. This prevents the puppy from moving off-screen during the transition.


## Flower countdown and danger score — twelve-petal pass

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Twelve-petal flower | Source updated | `scripts/flower_progress.gd` now builds twelve radial petals; `GameManager.FLOWER_PETAL_COUNT` caps saved progress at twelve and migrates older saves safely. Inspect the imported Blender flower in Godot to confirm it does not visually duplicate the procedural petals. |
| Cinematic petal fall | Source integrated, runtime unverified | Each newly confirmed milestone drops its petal with a delayed cubic fall, spin, drift, scale-away, brief red light flash and escalating camera rotation shake. Previously saved petals restore silently rather than replaying all effects on load. |
| Danger music progression | Source integrated, runtime unverified | After the puppy camera/input handoff, AudioDirector crossfades through the repository's existing `nastelbom-thriller`, `nastelbom-dramatic`, `nastelbom-intense` and `nastelbom-action` tracks as the twelve-petal count advances. Music volume rises toward the final petal. |
| Story milestone mapping | Not complete — source input required | The system remains event-driven. No petal is tied to an invented story event; the twelve confirmed event-to-petal assignments must be wired once the full puppy chapter chronology is confirmed. |
| Audio audition and final mix | Not verified | The selected MP3 files are present in the repository, but they have not been audibly auditioned or mixed in the Godot runtime here. Check transitions, loudness, loop points, music rights/attribution and mix against puppy movement/ambience. |
| Godot verification | Not run | Godot executable is unavailable in this work environment; parse/import, camera shake, save/load and twelve-step playthrough remain to be tested in Godot. |


## Existing Blender flower integration pass — 2026-12-23

- The existing `flower/Untitled.blend` asset is now instantiated as a child of the same `FirstFlower` node that owns the twelve-petal countdown script. It is no longer spawned as a separate duplicate flower beside the procedural countdown object.
- The countdown controller searches the imported model hierarchy for a node named `Bloom` and for exactly twelve `MeshInstance3D` nodes whose names contain `petal`. When it finds twelve named petals, it animates those authored meshes directly. Otherwise it creates a temporary twelve-petal procedural rig.
- If the Blender asset cannot be imported, the old simple procedural stem/bloom fallback is retained so the scene does not lose its flower entirely.
- **Important inspection limit:** the Blender binary could not be opened in Blender in this environment. The asset's internal object names, exact petal count, materials and shape are therefore not confirmed. If its petals are not named with “petal”, the controller will use the temporary rig; inspect and rename the authored meshes in Blender to let the real model drive the animation.
- **Verification:** source-reviewed only. Godot import, hierarchy discovery, actual model appearance, petal transforms, save/load and audio playback still require a Godot 4.3 runtime pass.

## Final reveal cinematic pass — 2026-12-23

- Expanded `scripts/final_reveal_sequence.gd` from a signal-only hook into a staged cinematic sequence. It still waits for both required conditions: the final petal's fall animation has completed and the witness puppy reaches the final-arrival trigger.
- The controller locks puppy input, creates a dedicated cinematic camera, fades into letterboxed framing, pushes the camera toward the distant scene, and animates a restrained gang/mother silhouette beat.
- The decisive action is hidden behind a full cut to black. The staging communicates the gang's beheading without showing injury, a severed head or gore. It then cuts to a close view of the puppy and gradually changes the eye materials to red emission; the story phase advances to ENDING after the transformation.
- Optional authored mother/gang silhouette scenes and an optional reveal audio player can replace the generated fallback silhouettes. The current fallback is deliberately only a blocking/lighting guide; it is not a final character model, rig, mocap performance or AAA-quality environment.
- The existing danger score is lowered during the reveal so the visual beat can take focus. No unverified sound effect or dialogue has been invented.
- **Still required for production quality:** author/assign the final mother and gang character scenes, rigged action/reaction animations, a confirmed final location and its Area3D trigger, final camera/lighting polish, and a properly licensed/auditioned sound cue. The trigger helper remains unplaced because the final location is not yet confirmed by the source story.
- **Verification:** source checks only. Godot is not installed in this environment, so parser/import, runtime tweening, camera ownership, animation, materials, audio playback and end-to-end story timing remain untested.


## Final reveal camera continuity correction (2026-12-23)

- Corrected `scripts/final_reveal_sequence.gd` so the reveal hides only the mother/gang silhouette actors after the obscured fatal action. The cinematic stage root remains active, preserving the reveal camera for the puppy close-up and gradual eye transformation; previously hiding the whole root also hid its child camera.
- The secondary gang silhouette is now tracked and hidden explicitly with the primary actors.
- Source inspection confirms the current procedural puppy blockout creates `EyeLeft` and `EyeRight` meshes, so the existing recursive eye lookup can animate those eyes. A production rig must preserve the eye-node naming contract or provide a rig-specific mapping.
- This is a source-level correction only. Godot is not installed in the work environment, so camera activation, GDScript parsing, rendering, audio timing and the full ending still require Godot runtime validation.


## Authored dog model hookup (2026-12-23)

- Connected the repository asset `res://dogs/Untitled.blend` to the playable mother and all four puppy actors through `_add_dog_model_or_fallback()`. The authored Blender scene is now preferred; procedural dog geometry is used only if Godot cannot import the asset.
- Existing authored `AnimationPlayer` / `AnimationTree` nodes are preserved. The legacy procedural gait script is attached only if the imported asset exposes the expected blockout pivot names and has no authored animation controller.
- The final reveal now also attempts to instantiate `dogs/Untitled.blend` for the mother's dark, non-graphic silhouette, applying a shared shadow material recursively. The geometric mother silhouette remains an import-failure fallback.
- Source inspection confirms all mother/puppy spawn paths and the final mother reveal now reference the authored asset. The repository currently exposes one dog Blender asset; this does not prove it contains separate mother/four puppy variants or a complete rig. Confirm model identity, scale, orientation, skeleton, materials and animation clips in Godot before treating it as final.
- Runtime import and animation verification remains outstanding because Godot/Blender are not installed in the work environment.

## Latest implementation increment — puppy-only, authored flower milestone trigger

- Added `scripts/flower_milestone_trigger.gd` and `scenes/interactables/flower_milestone_trigger.tscn` as a reusable world-space story trigger.
- The trigger only accepts the active player when it also carries the `playable_puppy` role, the saved story phase is exactly `PUPPY_JOURNEY`, and the one-time flower countdown has started.
- Each trigger requires a non-empty, author-assigned stable `milestone_id`; an unconfigured trigger warns and does nothing. The existing GameManager persistence rejects duplicate IDs and caps progress at twelve.
- Updated `scripts/forest_prologue.gd` so the mother and selected witness puppy receive explicit role groups during the real handoff. The mother role is removed when control transfers; only the selected puppy receives `playable_puppy`.
- No story event IDs or milestone placements were invented. The twelve confirmed puppy-chapter events are still absent from the recovered source, so this reusable trigger is intentionally not placed in the world until the user supplies/recovers that exact mapping.
- Verification: reviewed source-level role transition, phase/countdown gates and the existing persistent duplicate-ID guard. Godot is not installed in this environment, so GDScript parsing, scene import, Area3D overlap and in-game petal behaviour are **not runtime verified**.


## Tornado physical debris expansion — 2026-12-23

- Expanded `scripts/storm_controller.gd` beyond its original small-fragment set with a collision-enabled, dynamic vehicle-shell blockout, two fallen-tree-trunk bodies, three branch bodies and two large roof-sheet bodies.
- The vehicle shell has a compound chassis/cabin/roof collision setup and wheel collision supports. Large bodies are frozen until the storm starts, then join the same wind-reactive physics field and receive category-scaled launch impulses so the heavy vehicle is not given the same impulse as a light plank.
- Existing rain, particle debris, lightning, wind ramp-up, audio and smaller debris remain in place.
- These are clearly named physics blockouts, not finished scanned/photorealistic vehicle or tree assets. The repository contains car/tree ZIP archives, but their contents, import settings, licences and runtime suitability have not yet been inspected; this pass does not claim to have integrated them.
- **Verification:** source-level review only. Godot is unavailable in the work environment; GDScript parsing, collision stability, vehicle tipping/flight, debris-player impacts, performance and the full storm encounter have not been runtime-tested.


## Wind-reactive tree response correction — 2026-12-23

- Corrected `scripts/wind_reactive_prop.gd`: incoming wind now updates a dedicated target vector, while the visible canopy/trunk bend smoothly follows that target.
- Recovery now decays the target gust rather than directly cancelling the current bend every frame. This avoids the previous double-smoothing behaviour that could make sustained wind response weak or inconsistent.
- Added inspector ranges for tilt, response, recovery and reference wind force so the receiver can be tuned per authored tree pivot without code edits.
- The streamed region builder already attaches this receiver to imported tree visuals and fallback crowns, so the correction applies to those existing tree placements without adding new story events or changing region layout.
- **Verification:** source reviewed and commit pushed. Godot is unavailable here; parser/import, visual bending direction, stability under gusts, and performance with all streamed trees remain runtime-unverified.


## Flood debris update cost reduction — 2026-12-23

- `scripts/flood_controller.gd` now caches direct-child nodes in the `flood_debris` group and refreshes that cache on a configurable interval (default 0.5 seconds), instead of querying the entire SceneTree every rendered frame.
- Debris drift, wraparound, bobbing, rotation, water rise, current reporting, swim-volume callbacks and river/flood audio behaviour are unchanged.
- Invalid or reparented cached nodes are skipped safely during the update loop; newly added/removed group members are picked up at the next cache refresh.
- **Verification:** source-level replacement and structural checks only. Godot is unavailable in this environment; parser, flood scene import, physics overlap, debris behaviour and frame-time impact remain runtime-unverified.


## EnvironmentalObstacles module integration — 2026-12-23

- Added `scripts/environmental_obstacles.gd` as a reusable physics component for sequentially releasing collision-enabled rigid-body obstacles with configurable lateral impulse, downward bias, torque and release spacing.
- Integrated it into the existing Cave Passage bridge-collapse system. The bridge encounter still owns its original far-side player trigger, delay, sound, collapse order and story message; the shared module now owns the repeated rigid-body release/impulse sequence.
- The component rejects duplicate concurrent sequences, skips invalid/deleted/non-rigid nodes, and emits an `obstacle_released` signal for future impact/audio/VFX observers.
- No new bridge event, story beat, location or alternate route was added. Existing authored bridge pieces and their `collapse_order` metadata remain required.
- **Verification:** source-level integration only. Godot is unavailable in this environment; parser/type checking, scene startup, physics stability, collision response, and the collapse sequence must still be tested in Godot 4.3.


## CinematicDirector module — environmental event camera pass (2026-12-23)

- Added `scripts/cinematic_director.gd` as a reusable short-form cinematic camera owner for gameplay events.
- Integrated the director into the existing cave bridge collapse: when the player has crossed the bridge and the existing collapse trigger fires, control is briefly handed to a composed camera shot of the bridge, with eased camera movement and animated letterbox bars; control returns before the progressive plank release begins.
- The module locates the active mother/puppy controller and uses its existing control-enable API, then restores gameplay camera ownership and input after the shot.
- This is an initial reusable cinematic layer, not a claim that every story event is now fully cinematic. The flood, tornado, reunion/capture, chapter handoff and final reveal still need authored shot design, animation timing, audio mix and in-engine iteration at their confirmed story beats.
- **Verification:** source-level integration only. Godot is unavailable in this environment; verify camera ownership, controller discovery, tween properties, overlay sizing, scene teardown and uninterrupted physics in Godot 4.3.


## Cinematic event coverage — flood and tornado triggers (2026-12-23)

- Reused `CinematicDirector` from the existing `story_trigger.gd` event path for the already-authored `flooded_crossing` and `storm_front` checkpoints.
- The flood sequence starts its existing water rise/audio first, then briefly frames the water event with eased camera movement and letterbox bars. The puppies remain locked at the family home; this camera pass does not move them or add a new flood story beat.
- The storm checkpoint starts the existing tornado/wind event and storm audio, then frames the existing tornado controller. It does not change the approach distance, ramp-up timing or story progression.
- Corrected cinematic control ownership for both controller layouts: the mother controller is the CharacterBody3D script itself, while the puppy controller is a child node.
- **Scope:** these are initial cinematic passes on the existing event triggers. Final authored animation, shot-by-shot coverage, environmental reaction choreography, audio mixing, performance capture and in-engine camera polish are still required before any event can be called Game-of-the-Year quality.
- **Verification:** source-level review only; Godot runtime is unavailable here.


## Storm Ridge cinematic trigger integration — 2026-12-23

- Wired the reusable `CinematicDirector` into the actual `StormTrigger` path in `scenes/regions/storm_ridge.tscn` via `scripts/storm_ridge_encounter.gd`. This is the live 145 m approach trigger used by the streamed Storm Ridge, not only the legacy generic checkpoint hook.
- The tornado still starts immediately and retains its 18-second wind ramp; the camera then holds a composed wide approach shot of the storm while letterbox bars animate in and out.
- The player controller is paused only for the short shot and restored afterwards. Existing checkpoint save and storm audio calls remain intact.
- **Verification:** source-level only. Confirm trigger overlap after region streaming, camera focus at the 145 m approach distance, no duplicate storm start, and input restoration in Godot 4.3.


## Family reunion cinematic beat — 2026-12-23

- The existing mother-return distance gate now triggers a brief cinematic reveal after all four puppies become visible at the family home.
- The camera eases from the mother's gameplay view toward the four-puppy group, with letterbox framing, then restores the normal camera and movement. It does not move the puppies, change their family-home positions, or add dialogue/actions.
- The cinematic runs only on the first valid return reveal; the later puppy-chapter handoff continues to use its existing fade/camera transfer and does not replay the reunion shot.
- **Verification:** source-level only. The return threshold, shot framing, controller restoration and scene lifecycle need runtime testing in Godot 4.3.


## Mother capture / witness reaction cinematic beat — 2026-12-23

- After the authored capture sequence calls `complete_capture()` (meaning the mother is already visibly restrained), the cinematic director briefly frames the selected witness puppy before the existing mother-to-puppy handoff.
- The camera beat adds no new gang action, restraint animation, puppy movement, dialogue or story event; the capture choreography itself must still be authored and call this completion hook at the correct frame.
- Added an in-progress guard so duplicate animation callbacks cannot launch overlapping reaction shots or multiple chapter handoffs.
- **Verification:** source-level only. The restraint event timing, camera cut, controller restoration, and subsequent puppy handoff must be validated in Godot 4.3.


## Event-driven cinematic camera pass

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Shared environmental cinematic camera | Source-integrated | `scripts/cinematic_director.gd` temporarily takes camera/input ownership, eases into a composed event shot, animates letterbox bars, holds, restores gameplay camera/control and now supports optional restrained horizontal impact shake. |
| Event-specific impact response | Source-integrated | Cave bridge collapse uses a stronger short shake; Storm Ridge uses a restrained wind response; the flood crossing uses a very subtle water-impact response. Family reunion and witness reaction remain steady, without action-style shake. |
| Cinematic polish and runtime verification | Not complete | Camera framing, shot obstruction, letterbox safe areas, input restoration after scene changes, renderer compatibility, timing, sound mix and performance must be tested in Godot. This is a reusable camera foundation, not a finished authored cinematic sequence or a claim of GOTY quality. |

## Family opening — father departure implementation gate (2026-12-23)

**Current verified state**
- The narrative bible confirms that the father leaves to search for food, the mother has a meaningful interaction with him before he leaves, and he does not return during the events described.
- The opening scene currently spawns the mother and four puppies. Its scene resource does not instance a father character or a father-departure sequence.
- The inspected opening/story entry points expose generic story-phase advancement, but no authored father interaction/departure trigger is wired into the opening scene.
- The repository contains only one dog Blender source file (`dogs/Untitled.blend`). Its breed identity, mesh suitability, rig, skin weights, materials and animation clips remain unverified; it is not approved as the final father character or as a distinct family cast.
- Therefore the father-departure beat is **not implemented**. The existing phase enum/flags are not evidence of a playable or cinematic departure.

**Required implementation sequence**
1. Inspect and approve a distinct adult father-dog source model and its licence, skeleton, materials and scale. Do not silently reuse an unverified mother/puppy mesh as the father.
2. Integrate a father character with a verified canine rig and appropriate authored locomotion/idle clips.
3. Stage the source-confirmed meaningful mother/father interaction without inventing dialogue, gestures or motive.
4. Trigger the existing `FAMILY_OPENING -> FATHER_MISSING` transition from that authored departure beat, and persist it.
5. Keep the mother and all four puppies at the family home during the waiting period; only the mother begins the search when the source-defined waiting beat is complete.
6. Trigger `FATHER_MISSING -> MOTHER_SEARCH` from the authored end of that waiting beat. Do not start the search simply because the player walks a distance away.
7. Verify save/load at each phase and confirm all four puppies remain with the family while the mother searches.

**Acceptance gate**
- Father is a distinct, approved adult dog, not a recoloured duplicate or capsule placeholder.
- The departure is visible and coherent; the father does not simply disappear.
- No unverified dialogue, extra event, route, identity detail or explanation of his fate is added.
- The mother remains the first playable protagonist; the puppy chapter and twelve-petal countdown remain locked until the later, source-confirmed capture/handoff.
- Godot 4 runtime testing is required before this beat can be marked complete.

**Verification boundary:** This entry records a source/scene audit and the exact implementation gate. It does not claim that the father character, departure cinematic or phase triggers have been built or runtime-tested.


## Father abduction cinematic refinement — 2026-12-23

- Refined the existing father-abduction staging sequence: the large dark vehicle approaches the father's last-known position, stops, opens two hinged side-door proxies, and its two shadowed occupants step toward him.
- Added restrained warm headlamp spotlights to help the vehicle read clearly during the forest approach shot.
- Mother-player input and gameplay camera control are disabled while the cinematic owns the shot, then restored when the stage is cleaned up. The father is hidden only during the non-graphic cutaway that implies the abduction.
- **Art boundary:** the vehicle, hinged doors, people and lighting are procedural staging proxies. They are not final vehicle/character assets, authored door/locomotion animations, facial performances, or a final sound mix.
- **Verification:** source-level review only. The earlier GitHub Actions run was cancelled during import/parse, and no successful Godot 4.3 import/startup result has yet been observed for this refinement.

## Campaign length and anti-boredom target — 2026-12-23

- Added `docs/CAMPAIGN_PACING_4_TO_5_HOURS.md` as the campaign-wide duration and engagement standard.
- Main-story target: **285 minutes (4 h 45 min)**. Meaningful optional exploration target: another **30–45 minutes**, giving roughly 5 h 15–5 h 30 min for players who explore.
- The document budgets time across the already-established story sections and defines variety, pacing, player-agency, region-identity, checkpoint and playtest acceptance rules.
- It explicitly rejects padding through empty walking, repeated chores, forced waiting, generic collectible grind or unconfirmed flower milestones.
- **Status:** design target documented; this is not evidence that the current build already contains 4–5 hours of playable content. Duration must be demonstrated by a complete, measured Godot playthrough.
- **Verification:** documentation-only change; no Godot runtime or campaign playtest was run.

 
## Puppy chapter traversal and stealth foundation — 2026-12-23

- Added a dedicated sneak input (Z) to the puppy controls. Sneaking reduces movement speed, prevents sprinting/jumping while active, and tags the playable puppy for observer perception. The player can remain crouched while stationary.
- Added scripts/puppy_stealth_zone.gd, a reusable Area3D concealment volume. When the puppy is inside approved cover and sneaking, it receives the puppy_hidden state; leaving cover or standing up removes concealment.
- Added scripts/stealth_observer.gd, a reusable human/animal perception component with a forward vision cone, line-of-sight raycast, slower detection of a sneaking puppy, alert/lost states and gameplay messages. It is deliberately an observer component, not a fabricated NPC, patrol route or encounter.
- Flower pacing: the twelve petals remain milestone-triggered, not clock-triggered. The player gets the traversal and obstacle section between authored milestone triggers; a petal does not fall merely because a fixed number of seconds elapsed. Each fall animation is sequential, but the actual breathing room comes from the distance and playable challenge between confirmed story milestones.
- Content boundary: the components are reusable foundations only. They have not been placed around unconfirmed bushes, fallen branches, dogs or people, and no new story event, encounter order, NPC identity or location has been invented. Populate them only at positions supported by the original story and approved world layout.
- Verification: source-level checks only. Godot is not installed in the current execution environment; GDScript parsing, Area3D overlap, raycast occlusion, controller input, NPC perception, and real gameplay pacing are not runtime verified. These components are not yet evidence of a playable stealth encounter.


## Puppy traversal obstacle — low fallen branch (source-integrated reusable scene)

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Physical low-branch obstacle | Reusable scene created | `scenes/props/low_branch_crawl_obstacle.tscn` uses `scripts/low_branch_crawl_obstacle.gd` to create a solid fallen limb with a configurable low underside and broken-stub silhouette. |
| Standing blocked / sneaking clearance | Source-integrated | Puppy sneak collision now lowers its top while keeping the capsule's feet at the same world height; standing restores the original capsule height and offset. |
| Art direction | Blockout prop | Procedural cylinder branch is functional greybox geometry, not a final scanned/Blender tree asset. Replace its visuals with an approved fallen-tree asset while preserving tuned collision. |
| World placement | Not placed | The scene is reusable and can be instanced by level design. It has deliberately not been scattered into the forest or assigned to a petal milestone without the authoritative story chronology and approved puppy route. |
| Runtime verification | Not verified | Godot is unavailable in this environment. Confirm capsule/branch clearance, collision stability on slopes, camera clearance, and player movement in Godot 4.3 before marking complete. |

**Traversal tuning note:** the obstacle's default underside height is configured for the puppy's current provisional actor origin and sneak capsule. Re-tune after the final puppy rig/collision dimensions are imported; do not assume this greybox measurement is final-character certified.


## Fallen-branch visual pass — procedural bark and silhouette refinement

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Less primitive branch silhouette | Prototype improved | The reusable branch now has tapered trunk proportions, uneven broken limbs, bark knots and increased mesh segmentation. |
| Bark surface variation | Shader prototype integrated | `shaders/bark_procedural.gdshader` adds layered procedural grain, tonal variation, grooves and high roughness to reduce the flat plastic/wood look. |
| Collision remains independent | Source-integrated | The solid crawl-blocking capsule remains separate from render geometry so visual replacement does not silently change player clearance. |
| Final production asset | Not complete | The shader and procedural mesh are still a prototype. The repository contains a candidate photogrammetry asset archive at `other model/tree-broken-mossy-branch-pbr-photogrammetry-free.zip`, but its contents, topology, texture set, license and Godot import have not yet been inspected. Do not claim it is integrated or production-ready. |
| Runtime/art validation | Not verified | Godot is unavailable in this environment. Check shader compilation, UV orientation, texture scale, branch intersections, shadow quality and performance in-engine. |

**Quality bar:** do not treat procedural cylinders or placeholder dog/human meshes as final AAA art. Final acceptance requires inspected source assets, correct scale/orientation, authored materials and LODs, collision proxy, lighting review and an in-game screenshot/playtest.

## Puppy stealth connected to hostile encounter AI — 2026-12-23

- Integrated the reusable `StealthObserver` into the existing hostile `HumanEncounterActor` setup. Hostile actors now receive puppy spotted/lost signals from the observer and can begin pursuit only after its vision, range, concealment and line-of-sight checks succeed.
- Updated the radius-only `HumanAI` area to ignore bodies in the `playable_puppy` group. This prevents its immediate proximity callback from bypassing the puppy's sneak and cover mechanics; the legacy radius detector remains available for the mother's chapter.
- When the observer loses the puppy after the configured forget interval, the hostile actor drops that puppy target and returns to its patrol state. This is an AI response hook, not a new authored encounter or patrol route.
- No gang member, visitor, cover bush or obstacle has been placed at an unconfirmed story location. The reusable hostile scene now carries the perception integration when it is authored into an approved encounter.
- **Verification:** source-level checks only. Confirm Godot signal connection compatibility, raycast occlusion against the final character collision, detection while crouching/standing, cover enter/exit, pursuit start/stop, and multi-observer behaviour in Godot 4.3. Runtime and playtest verification remain outstanding.


## Hostile puppy encounter — movement-aware awareness and last-known-position search (2026-12-23)

- Extended `scripts/stealth_observer.gd` so detection time responds to player movement: sneaking increases the time needed to identify the puppy, remaining still while sneaking increases it further, and sprinting makes detection faster. Detection also accelerates as the puppy gets closer, while the existing vision cone, range, concealment and line-of-sight checks remain in force.
- Extended `scripts/human_encounter_actor.gd` with a configurable post-loss search state. After losing the puppy, a hostile actor moves toward the last seen position, checks a small configurable area for a limited duration, then resumes its existing patrol. If the observer sees the puppy again during the search, the actor returns to pursuit.
- The behaviour uses the existing hostile actor and observer; it adds no NPC, new encounter, location, dialogue, mission or story beat. The mother-chapter radius detector remains separate.
- **Source review:** confirmed that the existing spotted/lost signals still drive the actor, puppy concealment still routes through `puppy_hidden`, and the search state has bounded duration before patrol resumes. The search duration/radius and awareness multipliers are exported for later tuning against final character movement and level geometry.
- **Not runtime verified:** Godot 4.3 must still validate GDScript parsing, raycast occlusion, visibility loss/reacquisition, search movement around obstacles, patrol restoration, stone cooldown interaction and multi-enemy behaviour. GitHub Actions run 41 was queued at the time of this note; queued/in-progress is not a pass.
- **Visual limitation:** the hostile human model remains the existing procedural blockout. This pass improves gameplay logic only; it does not claim final character art, animation, navigation-mesh pathfinding or a completed authored stealth encounter.


## Puppy stealth — overlapping cover ownership fix (2026-12-23)

- Fixed a concealment edge case in `scripts/puppy_stealth_zone.gd`: if two approved cover volumes overlap, exiting one volume no longer removes the hidden state while the puppy remains inside the other.
- Each cover volume registers its own instance ID on the puppy; concealment remains active only while the puppy is sneaking and at least one cover source remains.
- Cover-source cleanup runs on body exit, stale overlap cleanup and volume teardown.
- No cover locations, story beats, patrols or encounter placements were added.
- **Verification:** source review only. Godot 4.3 parser/import and runtime overlap tests are still pending in GitHub Actions; test overlapping areas, exiting one while remaining in another, standing up inside cover, and deleting a cover volume while occupied.


## Puppy stealth cover — automated Godot regression test (2026-12-23)

- Added `tests/test_puppy_stealth_zone.gd`, a headless Godot SceneTree test that creates a puppy and two overlapping concealment Areas at runtime.
- The test checks six assertions: initial concealment, remaining hidden after leaving one overlapping volume, only one cover source remaining, standing up cancels concealment, sneaking restores it, and removing the final volume clears it.
- Added the test to `.github/workflows/godot-validation.yml` after import and startup smoke checks.
- This is the first automated runtime regression check for the cover ownership fix. Its result is pending until the latest GitHub Actions run completes; do not mark the test passed based on source review alone.


## Hostile vision facing alignment — 2026-12-23

- Corrected the hostile encounter actor's facing ownership: its CharacterBody3D root now turns with its patrol/chase movement and during last-known-position searching, rather than rotating only the visual child mesh.
- The `StealthObserver` reads the actor root's forward axis (`-global_basis.z`), so the vision cone now follows the direction the hostile actor is actually facing instead of remaining fixed to its original world orientation.
- Corrected the yaw target for Godot's -Z forward convention. This aligns visual facing and perception for the procedural actor while preserving its existing movement and state transitions.
- **Verification:** source-level change only. Godot 4.3 import/startup and in-engine vision-cone tests remain required; do not mark runtime verified until CI and scene playtests complete.


## Stealth cover overlap filtering — 2026-12-23

- Corrected the periodic overlap refresh so it updates concealment only for bodies that are actually in the `playable_puppy` group.
- Previously, the refresh call sat outside that guard and could attempt to use the puppy variable for an unrelated overlapping physics body.
- The existing six-assertion overlapping-cover regression test remains the runtime check for cover ownership. Godot 4.3 CI must still complete successfully before this fix is marked verified.
