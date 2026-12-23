# THE LAST PETAL — Godot 4 prototype

This branch adds the first playable Godot foundation while preserving all original Blender files and ZIP archives.

## Open
1. Install Godot 4.3+ and Blender 3.6+.
2. Open this repository folder in Godot and let the importer finish.
3. Configure the Blender executable in Editor Settings if Blender assets do not import.
4. Run the project.

## Controls
- WASD / arrows: move
- Mouse: camera
- Shift: run (uses stamina)
- Space: jump (in water, swim upward; Ctrl swims downward)
- E: contextual interaction (look at an interactable; the matching action prompt appears on screen)
- B: bark (nearby farm chickens scatter)
- R: drink (only near the riverbank)
- P: play (nearby puppies respond with playful hops)
- Q: sniff (queries authored scent markers when present)
- C: sit / rest
- F1: show / hide the on-screen controls card
- F2: toggle mouse capture / clickable HUD-button mode
- Esc: pause

The gameplay HUD now includes a styled action bar with clickable **BARK**, **DRINK**, **PLAY**, **SNIFF** and **SIT** buttons. Press **F2** to release the mouse and click the buttons; press F2 again to return to camera look. Keyboard shortcuts remain available at all times. Bark startles nearby farm chickens, drink is restricted to the river area, play makes nearby puppies respond, sniff searches scent-marker groups; reusable hidden-until-sniff clue markers can be authored with `scenes/interactables/scent_marker.tscn` (none are placed in the father-search route yet), and sit triggers a short rest pose. These are functional prototypes, not final animation/audio or a completed scent system; Godot runtime and multi-resolution checks remain outstanding.

## Story phase handoff prototype

After the mother approaches the original family home and the capture sequence advances the saved story phase to `PUPPY_JOURNEY`, the current scene transfers player input to one configurable witness puppy (default: puppy 1), then fades to black, activates the puppy camera, and fades back in. The other three puppies remain at the family home; they do not follow the playable puppy. The flower is hidden during the mother's chapter and becomes visible for the puppy chapter. The flower-countdown start state is recorded only after the puppy camera becomes active; it does **not** yet run a wall-clock timer or determine the unconfirmed petal milestones. This handoff and puppy controller are source-integrated prototypes and have not been runtime-tested in Godot.

## Current playable slice
- Forest exploration with procedural fallback trees and atmosphere.
- The playable character is the mother dog. The four puppies follow and play with her only during the peaceful family opening. When the mother-search phase begins, they are locked to the original family home and hidden until she returns within the family-area reveal radius. They do not accompany her through the search, flood, storm, cave or bridge.
- A generic interactable flower prototype and persistent flags; this is **not** the final red-rose petal countdown. The rose must remain complete throughout the mother's chapter, and the petal sequence must begin only after the puppy character switch. That final rose system is not yet implemented.
- Forest birds and river ambience, switching to rain and tornado audio when the storm story trigger is reached.
- Checkpoint-aware Continue and player spawning, with Escape remaining available while paused.
- Animated river shader with a real water Area3D, current-driven swimming for the mother dog, checkpoint-triggered gradual flood rise, drifting timber visuals and positional river/flood audio. Buoyancy and full fluid simulation are still outstanding.
- Hillside village with six walkable house shells, hinged contextual doors, window openings, simple interior furniture, a market shelter, well, fence and warm practical lights. Architecture remains a procedural blockout, not finished realistic house assets.
- Expanded cave blockout with a traversable floor, repeated rock arches, wall boulders, stalactite/stalagmite shapes, torch lighting, positional cave ambience and a small abandoned camp. A physics-driven bridge spans a floor gap and collapses after the player reaches the far-side trigger.
- Cave landmark and a distant tornado using the original animated GLB rig, lightning flashes, story-gated wind forces, vegetation sway and positional tornado audio.
- Prototype trigger/checkpoint zones currently label the missing-father, flooded-crossing, cave-track and storm beats. These are technical placeholders, not a verified chronological scene sequence or final narrative dialogue; exact ordering must follow `docs/STORY_BIBLE.md` and the recovered original script.

## Opening farm activity — first interactive prototype

The opening forest scene now includes a nearby chicken pen and a simple farm shed. Six chickens wander, peck and flee when the mother approaches. Aim at a nearby chicken and press **E** to pick it up; the farmer notices, shouts through a temporary visual cue and chases the player. The player can escape toward the meadow; if caught, the chicken is returned to the pen.

This is a **prototype gameplay implementation**, not the finished farm chapter:
- Chicken and farmer visuals are procedural blockout meshes, not the final rigged assets.
- Farmer/chicken animation, voice, authored farm props and cinematic polish remain outstanding.
- The park visitor, truck, gang route and their full story progression are not implemented yet.
- Godot runtime testing has not been performed in this environment.

See `docs/IMPLEMENTATION_BACKLOG.md` for the complete feature-by-feature status and acceptance gates.

## Park visitor, truck and gang foundations

Reusable scene prototypes are now available:
- `scenes/characters/park_visitor.tscn`: neutral human actor.
- `scenes/characters/gang_member.tscn`: hostile human actor with basic detection/chase and a non-graphic warning-stone reaction.
- `scenes/props/truck_blockout.tscn`: parked truck blockout prop.

These are not yet placed in the story world. The actor visuals are procedural placeholders, movement is simple direct pursuit/patrol rather than navigation-mesh AI, the truck is not drivable, and no capture/cinematic sequence is implemented. Exact placement and chronology remain gated on the original story source.

## Expanded world layout (new blockout pass)

The region names and order below are technical blockout labels only, not canonical story geography or scene order. The exact family-farm/park/truck/gang/cave/flower route is not yet recovered.
- The walkable ground footprint is extended to cover a much larger north-south route instead of ending around the first forest set piece.
- Added connected regional foundations: Pinewood Expanse, Floodplain Valley, Old Quarry, Overgrown Farmland, Riverside Ruins and Storm Ridge.
- Added long connecting trails, quarry rock faces and abandoned conveyor supports, crop rows and farmhouse, ruined settlement shells, and ridge landmarks.
- Entering a region records a visit flag in the save and displays its short environmental-story introduction.
- These regions currently use procedural placeholder geometry and a shared ground footprint. Their PackedScenes stream by proximity, but they are not independent terrain chunks with seamless edges or final sculpted art. Runtime performance and collision still require Godot testing.

## Pack behavior status

The prologue now makes the mother dog the playable protagonist and spawns four puppy followers. Until the original dog Blender file is visually inspected and its breed/rig are verified, the mother and puppies use a clearly temporary procedural dog silhouette with a speed-driven gait. Puppy movement has formation offsets and basic separation; it is not yet navigation-based AI, a professional rig, or individual personality behaviour.

## Asset integration status
Original dog, tree, world and flower Blender files and all ZIP archives remain preserved. The tree/world/flower import paths remain conditional on Godot's Blender importer; the dog file is intentionally not used for the playable mother until its visual design and rig are verified. ZIP archives still need selective extraction, optimization, rigging/animation review, licence checks, and export to GLB.

## Remaining production work
- The village now has walkable house shells, hinged doors and simple furnishings; the cave has a physics-driven bridge-collapse blockout. Both still need authored high-detail models, textures, props, NPCs, collision review and performance optimization.
- The flood remains a prototype: the water volume, current-driven swimming, gradual level rise and positional audio are implemented, but buoyancy, water drag, splashes, foam, physical debris and flooded-route navigation are not.
- The mother and puppies currently use temporary procedural silhouettes with a speed-driven gait. Professional skeleton rigs, AnimationTree blending, facial acting, swimming recovery and distinct puppy AI remain outstanding.
- The cave bridge collapse is physics-driven at blockout level; a polished cinematic sequence with authored camera choreography, character acting, facial animation, sound mix and seamless transitions is not implemented.

## Honest status
This is an expanding prototype, not a finished AAA game. The new story route and set pieces are implemented as a blockout; authored character animations, cinematic cutscenes, full combat/stealth, voice acting, sound design, and a complete ending remain future work. Test the project in Godot on the target PC and adjust asset scale/orientation before calling it production-ready.


## Canon and asset records
- Story bible and chronology ledger: `docs/STORY_BIBLE.md` (source audit, confirmed scene constraints and explicit unknowns; do not invent missing events).
- Story guardrails: `docs/STORY_CANON.md` (only user-confirmed canon; unrecovered details are marked explicitly).
- Asset inventory and licence status: `docs/ASSET_FORENSICS.md`.
- Verified third-party attribution: `CREDITS.md`.
- Expanded world layout: `docs/WORLD_LAYOUT.md`.


## Puppy traversal and flower milestone prototype

The puppy controller now reuses authored scent markers with **Q** and implements the existing flood controller's water-state interface, including current-aware swimming movement. This is still a direct-control prototype without a final rig or swimming animation.

The flower now has **12 petals**. The existing Blender flower asset is integrated as the single flower model; when it exposes twelve mesh nodes named with “petal”, the controller animates those authored petals directly. Otherwise it uses a temporary procedural twelve-petal rig. Each newly confirmed milestone triggers a cinematic fall with a brief red flash and escalating camera shake. Petal progress is saved and can only advance after the puppy chapter handoff and the one-time flower countdown-start state. The danger score crossfades through four existing repository tracks — thriller, dramatic, intense and action — and grows louder as the petals disappear. No story event has been assigned to a petal without confirmation; the exact twelve event-to-petal mapping still needs the final puppy-chapter chronology.

Godot runtime/import, animation, save/load and full-playthrough verification remain outstanding.

The AudioDirector crossfades forest birds and storm rain, and now adds a four-stage danger score for the puppy flower countdown using MP3 tracks already in `music/`. The selected tracks have not been audibly auditioned in this environment; final listening, loudness/loop checks, licence review, positional placement and story-specific mixing remain required.

The procedural dog placeholder has been improved with shoulder/hip pivot nodes for leg motion and stamina-driven fatigue posing. It remains a procedural blockout; a verified German Shepherd mesh, skeleton, skin weights, AnimationTree and production animation clips are still required.


## Final story reveal clarification
The witness puppy's eyes turn red because he arrives too late and witnesses the gang beheading his mother. The shock and grief of seeing her killed cause the gradual transformation. Stage this non-graphically using silhouette/off-screen action, restrained sound and the puppy's reaction; do not show gore or imply a rescue.
