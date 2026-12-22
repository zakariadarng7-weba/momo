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
- Shift: run
- E: interact with the flower
- Esc: pause

## Current playable slice
- Forest exploration with procedural fallback trees and atmosphere.
- Mother dog follows the player while four puppies follow her in a loose formation with basic separation behavior.
- Interactable symbolic flower and persistent story flags.
- Forest birds and river ambience, switching to rain and tornado audio when the storm story trigger is reached.
- Checkpoint-aware Continue and player spawning, with Escape remaining available while paused.
- Animated river shader with drifting timber debris and a walkable wooden bridge (visual current only; no buoyancy or player-swimming physics yet).
- Hillside village blockout with six houses, pitched roof silhouettes, doors, windows, a market shelter, well, fence and warm point lights. These are procedural placeholder buildings, not finished realistic house assets.
- Expanded cave blockout with a traversable floor, repeated rock arches, wall boulders, stalactite/stalagmite shapes, torch lighting and a small abandoned camp area.
- Cave landmark and distant animated tornado with lightning flashes.
- Story trigger zones introduce the missing father, the flooded crossing, cave tracks, and approaching storm.

## Pack behavior status\nThe prologue now spawns a mother dog and four puppy followers. They reuse the repository dog asset when Godot imports it successfully and use simple colored capsule fallbacks otherwise. Puppy movement has formation offsets and basic crowd separation; it is not yet full navigation, animation blending, or individual personality AI.\n\n## Asset integration status
The dog, tree, world and flower Blender files are referenced by the scene loader when Godot can import them as PackedScenes. Fallback geometry keeps the prototype usable if import is not configured. ZIP archives are preserved untouched and still need selective extraction, optimization, rigging/animation review, and export to GLB.

## Remaining production work
- The village and cave are still procedural blockouts; they need authored high-detail models, textures, props, interiors, collision review and performance optimization.
- The river still has visual waves and drifting props only. A complete flood simulation with forces, buoyancy, swimming, current hazards and water-level progression is not implemented.
- The dogs still use basic follower movement and placeholder geometry when imported assets are unavailable. Professional rigged locomotion, gait blending, facial animation and individual behavior are not implemented.
- Full cinematic sequences with authored camera choreography, character acting, animation, sound and transitions are not implemented.

## Honest status
This is an expanding prototype, not a finished AAA game. The new story route and set pieces are implemented as a blockout; authored character animations, cinematic cutscenes, full combat/stealth, voice acting, sound design, and a complete ending remain future work. Test the project in Godot on the target PC and adjust asset scale/orientation before calling it production-ready.
