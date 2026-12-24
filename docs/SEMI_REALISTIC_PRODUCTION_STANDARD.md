# THE LAST PETAL — Semi-Realistic Visual Production Standard

Status: production acceptance standard for the existing Godot 4 project.
References: visual fidelity targets only — The Last of Us Part II and Resident Evil 4 Remake. No copied characters, environments, assets, compositions, or distinctive art identity.

## Non-negotiable direction

The complete game must read as one coherent semi-realistic production. A realistic hero dog placed in a low-poly/blockout world is not an acceptable final result. Character models, animation, terrain, architecture, vegetation, props, lighting, weather, VFX, camera, and audio must be developed to a consistent quality bar.

This standard does not claim that the current prototype already meets it. Existing procedural geometry remains useful for gameplay iteration, but must be visibly classified as blockout until replaced and validated.

## Visual acceptance gates

### 1. Characters and animals
- Mother: recognizable white, medium-sized female German Shepherd; verify the source mesh in Blender before approval.
- Father: distinct adult-dog silhouette, coat and markings; must not be a recolour-only duplicate of the mother.
- Four puppies: puppy proportions, shorter limbs/muzzle, softer silhouette, individual readable markings and scale.
- Humans: consistent anatomy, clothing materials, facial/body acting and suitable rigs for farmer, park visitor and gang members.
- Production gate: clean deformation topology, verified skeleton hierarchy, skin weights, correct scale/orientation, PBR materials, facial/ear/tail controls where appropriate, and tested animation clips.
- No procedural capsule/primitive character may be labelled final.

### 2. Animation
- Canine locomotion must use a verified rig and animation clips with blended idle, walk, trot, run, sprint, turn, stop, jump/land, swim, sniff, drink, play, rest and fatigue states.
- Blend locomotion by measured speed and turn direction; prevent foot sliding and ground penetration.
- Use AnimationTree/state machines and root-motion or in-place motion consistently.
- Human characters require locomotion, task actions, reactions and story-specific acting.
- Every clip must be checked in Blender and in Godot; a filename alone is not proof that an animation works.

### 3. Environments and world scale
- Preserve the large connected-world ambition. Do not reduce the game to a small forest and a handful of houses.
- Replace procedural terrain with authored, sculpted terrain and coherent transitions between the established regions.
- Use layered PBR ground materials, biome blending, erosion/rock detail, roots, leaf litter, grass variation, believable tree silhouettes, natural clutter and authored landmarks.
- Buildings need coherent architecture, roofs, openings, trim, weathering, interiors, furniture, collision and story-appropriate props.
- Use modular kits only where they can be varied convincingly; avoid obvious repetition and tiled patterns.
- Maintain region streaming, LODs, instancing and collision budgets without shrinking the intended geography.

### 4. Materials and rendering
- Use physically based materials with appropriate albedo, normal, roughness and ambient-occlusion data where available.
- Avoid flat single-colour materials as final surfaces.
- Keep texel density and material response consistent across characters, props and environments.
- Use calibrated exposure, natural key/fill lighting, contact shadows, fog and restrained post-processing.
- Wetness, mud, fur, bark, stone, metal, wood and water must have visibly different surface response.
- Do not add expensive effects unless they improve the image or gameplay.

### 5. Weather and destruction
- Flood, tornado, rain and cave-bridge collapse must alter traversal and the environment, not merely play particles.
- Large objects (vehicles, trees, structural pieces) require authored meshes, correct pivots, collision and staged physics/animation.
- Keep small debris, dust and particles as supporting effects; they cannot substitute for large-scale destruction.
- Wind response must affect foliage and loose props plausibly while preserving stable player control.
- Persistent damage and alternate routes must be driven by explicit world-state data.

### 6. Audio
- Audition every candidate sound before assignment. Record source, licence, loop points, loudness and intended use.
- Use positional 3D audio for world sources and controlled buses/crossfades for ambience and music.
- Footsteps, panting, barks, water, wind, debris and impacts must match the active character and event.
- Do not claim a sound library is integrated merely because files exist in the repository.

## Asset intake pipeline

For every candidate asset, record:
1. Source URL, creator, licence and attribution requirement.
2. File type, size, dimensions, scale and orientation.
3. Mesh/material/texture inventory and missing dependencies.
4. Skeleton, skin weights and animation clips.
5. Polygon/texture budget and proposed LODs.
6. Blender inspection result.
7. Godot import result and scene path.
8. Collision/navigation/audio setup where relevant.
9. Runtime screenshot or test evidence.
10. Final decision: approved, needs correction, prototype-only, rejected.

Keep original Blender files and ZIP archives unchanged. Work on copies and exported GLB/GLTF derivatives. Never use an asset in a release build until its licence is recorded.

## Definition of done

A visual feature is complete only when:
- its source asset and licence are identified;
- it is imported into the correct Godot scene;
- materials, scale, skeleton, animation and collision are checked;
- it is viewed in the actual target lighting;
- it passes runtime and performance checks on the target hardware;
- it matches the visual direction of adjacent assets.

A procedural substitute, untested import, screenshot from an asset marketplace, or source-level code check does not pass this gate.

## Practical production order

1. Validate the original dog, tree, world and flower Blender files; inspect the human/chicken/vehicle archives.
2. Approve one final mother-dog asset and complete the canine rig/animation pipeline before duplicating variants for the father and puppies.
3. Build a consistent environment material and vegetation pipeline; replace the prologue's most visible blockout assets first.
4. Build modular farm, village, park, truck, cave and gang-location kits from verified licensed assets.
5. Integrate weather/destruction assets into authored gameplay sequences.
6. Re-light, optimize and test each connected region; then complete full-playthrough QA.

## Current known boundary

The existing branch is a playable foundation/blockout, not a production-ready game. Nine expanded region PackedScenes are streamed by proximity, but their terrain is generated from procedural noise heightfields and their props are predominantly blockout geometry. The opening village is still a procedural blockout. The dedicated Cave Passage scene owns the cave shell, bridge and rockfall; the duplicate cave previously generated near the opening village has been removed from the prologue builder. The Storm Controller is attached to the Storm Ridge scene, but import and runtime behaviour remain unverified. The supplied dog Blender asset is referenced by the character spawn path, but its identity, rig, materials and animation clips have not been verified in Blender/Godot; procedural fallbacks remain. This document sets the acceptance bar and does not mark any of those items complete.
