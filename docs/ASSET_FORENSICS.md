# THE LAST PETAL — Asset Forensics Inventory

Audit branch: `ai/the-last-petal-foundation`

This inventory separates facts visible in repository metadata and archive tables from facts that still require Blender, Godot, playback or licence verification.

## Repository-wide inventory

The recursive Git tree at audit commit `f3f789b4adcce5153b851d35fce10ad0945b9c92` contains 812 files (recounted from the complete, non-truncated Git tree):

| Type | Count | Notes |
|---|---:|---|
| Godot project | 1 | Godot 4.3 project, Forward+ renderer |
| Godot scenes | 15 | Main menu, prologue and region/encounter scenes |
| GDScript | 33 | Gameplay, world, audio, AI and interaction systems |
| Blender files | 14 | Includes dog, world, tree, flower and explosion assets |
| Blender backup | 1 | `.blend1` backup; preserve original |
| GLB | 1 | `other model/tornado_2.glb` |
| ZIP archives | 38 | 4 under `human/`, 34 under `other model/` |
| MP3 audio | 41 | Sound/music candidates; not all auditioned |
| VDB caches | 617 | Explosion/smoke simulation caches |
| Ember cache | 1 | Explosion package |
| Markdown | 10 | Project documentation, story canon, implementation and asset audits |

The root `.gitattributes` only enables text normalization. It contains no Git LFS tracking rules. A complete binary-object LFS pointer scan has not been performed.

## Directly inspected asset metadata

### Tornado GLB — ready candidate, licence identified

Path: `other model/tornado_2.glb` (11,176,232 bytes).

The embedded glTF 2.0 JSON was parsed directly. It reports:
- 50 nodes and 5 meshes.
- 1 PBR material, 2 embedded PNG textures.
- 3 skins (22, 6 and 1 joints).
- 1 animation named `Animation`, with 73 channels affecting rotation, scale and translation.
- Embedded attribution: Jacob Quintana, Sketchfab model “Tornado 2”.
- Licence: **CC-BY-4.0**; source: `https://sketchfab.com/3d-models/tornado-2-fba2518b48564557a07d15bed8577e8d`.

The game now attempts to play the imported AnimationPlayer clip and retains the source GLB. This is a metadata-verified animated asset, but Godot import and runtime playback still need testing.

### Selected ZIP central-directory inspections

The archive directory tables were inspected without modifying or extracting the originals:

| Archive | Verified contents | Current assessment |
|---|---|---|
| `human/chicken.zip` | `fullpollo.fbx` plus two PNG textures | Needs FBX import, scale, rig/animation and licence checks |
| `other model/bridges.zip` | One Blender file | Needs Blender inspection and GLB conversion |
| `other model/cave.zip` | Nested `Goblincave.zip` plus seven baked JPG textures | Needs nested archive inspection, material mapping and conversion |
| `other model/fence-psx.zip` | FBX plus one PNG texture | PSX-style naming conflicts with the semi-realistic target; do not use as final art |
| `other model/tree-wind-system.zip` | Blender file plus 15 texture maps (AO, normal, SSS, opacity, ORM/roughness, bark/branch/grass maps) | Strong foliage candidate; needs Blender inspection, texture relinking and GLB/Godot validation |
| `other model/tree-animate.zip` | Blender file plus 11 texture maps | Animation is not proven by the archive listing; inspect the actual Blender file |
| `other model/grass-pack-of-9-vars-lowpoly-game-ready.zip` | FBX plus albedo, normal, alpha, AO and gloss maps | Texture-complete candidate, but low-poly visual style needs review |
| `other model/low-poly-trees-free.zip` | Blender file plus diffuse, normal, roughness and opacity maps | Style may conflict with the semi-realistic target; inspect before use |
| `human/kara-detroit-become-human.zip` | `Idle.fbx` plus 13 named character texture maps | Only an Idle-named FBX is visible in the archive table; rig, other clips, identity suitability and licence remain unverified |
| `other model/tornado-2.zip` | Nested ZIP plus cloud texture | The separate GLB is the better verified integration candidate |

No licence/readme file appeared in the inspected ZIP central directories. This does **not** prove the assets are unlicensed; it means the licence evidence has not yet been found.

## Binary assets not yet validated

- `dogs/Untitled.blend` (28.8 MB): preserved. Its compressed Blender payload has not been opened in Blender. A source-name string suggests a Sheltie-labelled source asset, so it is **not approved** as the white medium-sized German Shepherd mother until visual inspection confirms the design.
- `tree/Untitled.blend`, `world/Untitled.blend`, `flower/Untitled.blend`: preserved; topology, materials, scale and Godot import remain unverified.
- `human/farmer.zip` (79 MB), `human/human.zip` (53.6 MB), and larger environment packages: archive payload inspection was blocked by the available response-size limit. Their contents are not assumed.
- The 617 VDB caches and the explosion Blender projects are simulation source/cache assets, not ready-to-use Godot effects. They need conversion to supported mesh sequences, flipbooks or particle resources.
- All 41 MP3 files were enumerated by filename and size. They have **not** been listened to in this environment; quality, exact content, loop points, loudness and licences remain unverified.

## Current code-to-asset integration audit

The following status is based on source references and scene/script inspection at the audit commit, not on a running Godot session:

| System | Source-level evidence | Honest status |
|---|---|---|
| Forest trees | `forest_prologue.gd` and `world_region.gd` load `res://tree/Untitled.blend`; both attach trunk collision and a wind receiver | Integrated by source reference; Godot import, appearance and collision behaviour still need runtime validation |
| Tornado | `storm_controller.gd` loads `res://other model/tornado_2.glb`, searches for an AnimationPlayer and starts the first non-RESET clip | Integrated by source reference; animation import/playback and visual quality still need runtime validation |
| Cave and wooden bridge | `cave_passage.tscn` instantiates `cave_passage_builder.gd` and `cave_bridge_collapse.gd`; bridge planks are generated inside the cave and progressively released | Functional prototype logic in source, but cave shell/bridge visuals are primitive generated geometry; the archived cave/bridge models are not yet integrated |
| Farm chicken | `farm_chicken.gd` implements peck/wander/flee/steal behaviour | Interaction prototype; visual is explicitly named `Chicken_Blockout`; chicken ZIP remains an archive |
| Farmer | `farm_farmer.gd` implements patrol/chase/return behaviour | AI prototype; visual is explicitly named `Farmer_Visual_Blockout`; farmer ZIP remains an archive |
| Cars, rocks and other environment packs | ZIP files are present in repository inventory | Not integrated merely by being present; archive contents and compatibility remain to be checked |
| Dog family | `dogs/Untitled.blend` is present, while current prologue still builds a fallback dog visual | Do not mark the supplied dog model as integrated or approved until rig, breed, materials and animations are inspected |

**Important distinction:** the current cave, chicken and farmer systems are gameplay prototypes, not final AAA art. The repository contains promising archive candidates, but their actual models have not been extracted, converted, licensed and validated in Godot yet.

## Classification

1. **Ready candidate:** tornado GLB — embedded textures, skins, animation and CC-BY-4.0 attribution verified; Godot runtime test pending.
2. **Needs improvement:** tree-wind-system PBR foliage package and other texture-backed environment packages.
3. **Needs rig/animation verification:** dog Blender file, chicken FBX, farmer/human archives, tree-animate Blender asset.
4. **Needs conversion:** Blender and ZIP assets, nested archives, FBX files, VDB/Ember caches.
5. **Avoid as final art:** packages explicitly labelled PSX/low-poly where they conflict with the requested semi-realistic visual direction.
6. **Production assets still needed or not yet validated:** white German Shepherd mother rig, father/puppy-specific dog variants and animations, farmer/chicken character animation, visitor/gang NPCs, farm/park/truck assets, high-quality terrain and cave/bridge materials.

## Preservation and verification policy

- Original `.blend`, `.blend1`, ZIP, GLB, MP3, VDB and Ember files were not deleted or overwritten.
- No unverified asset is described as production-ready.
- No licence is inferred from a filename or source website name.
- Godot/Blender import, animation playback, physics, audio audition and runtime performance remain unverified until the project is run with the required tools.

## Complete ZIP archive filename inventory

All 38 ZIP files and their repository sizes were enumerated. Only the selected archives in the table above had their central directories opened.

**Human packages (4):**
- `human/chicken.zip` — 12,226,676 bytes
- `human/farmer.zip` — 79,584,125 bytes
- `human/human.zip` — 53,640,351 bytes
- `human/kara-detroit-become-human.zip` — 29,467,584 bytes

**Environment and prop packages (34):**
- `other model/40-rocks.zip` — 6,705,571 bytes
- `other model/beach-002.zip` — 46,971,041 bytes
- `other model/bridges.zip` — 3,263,532 bytes
- `other model/cave.zip` — 15,504,823 bytes
- `other model/damaged-wall-realityscan.zip` — 78,086,096 bytes
- `other model/downtown-buildings-set-low-poly-model.zip` — 44,845,676 bytes
- `other model/fence-psx.zip` — 145,189 bytes
- `other model/forest-wooden-path-bridge-tile-broken-2.zip` — 19,981,009 bytes
- `other model/free-skybox-uncanny-forest.zip` — 2,925,773 bytes
- `other model/generic-passenger-car-pack.zip` — 26,675,008 bytes
- `other model/grass-pack-of-9-vars-lowpoly-game-ready.zip` — 2,692,300 bytes
- `other model/industrial-asset-pack-free.zip` — 79,962,273 bytes
- `other model/industrial-wasteland-pack.zip` — 71,565,478 bytes
- `other model/ivy-pack-12-variations-lowpoly-lods.zip` — 21,646,892 bytes
- `other model/low-poly-trees-free.zip` — 18,798,801 bytes
- `other model/old-rusty-car.zip` — 14,779,678 bytes
- `other model/pine-trees-pack-lowpoly-game-ready-lods.zip` — 90,031,279 bytes
- `other model/pit-kiln-anasazi.zip` — 28,924,054 bytes
- `other model/psx-style-vintage-wall-clocks.zip` — 226,454 bytes
- `other model/rain-drops-circles-download-like-please.zip` — 12,953,758 bytes
- `other model/realistic-scene-3d.zip` — 56,934,237 bytes
- `other model/rigged-animated-weeping-willows.zip` — 73,014,597 bytes
- `other model/rocks-variants.zip` — 50,495,429 bytes
- `other model/salt-domes-13-14-iran.zip` — 74,238,159 bytes
- `other model/stylised-rocks-asset-pack.zip` — 58,594,272 bytes
- `other model/sutton-hoo-ship-archaeology-site-suffolk-england.zip` — 90,133,050 bytes
- `other model/tornado-2.zip` — 7,002,830 bytes
- `other model/tree-animate.zip` — 7,234,970 bytes
- `other model/tree-broken-mossy-branch-pbr-photogrammetry-free.zip` — 24,530,906 bytes
- `other model/tree-wind-system.zip` — 15,962,025 bytes
- `other model/trees.zip` — 26,911,821 bytes
- `other model/unreal-engine-4-sky.zip` — 2,435,800 bytes
- `other model/wip-lowpoly-people-2.zip` — 4,690,911 bytes
- `other model/zhiguli-soviet-cars.zip` — 30,439,998 bytes

## Complete MP3 filename inventory

All 41 MP3 files were enumerated. Filenames are useful for search categorization only; they are not proof of actual audio content or quality.

- `alexzavesa-breaking-glass-1-468383.mp3`
- `alexzavesa-breaking-glass-6-468382.mp3`
- `allyinnature-running-stream-water-sound-239612.mp3`
- `audiopapkin-barking-two-large-dogs-296527.mp3`
- `dragon-studio-air-conditioner-584740.mp3`
- `dragon-studio-car-crash-sound-effect-376874.mp3`
- `dragon-studio-car-drive-by-whoosh-450445.mp3`
- `dragon-studio-car-honk-386166.mp3`
- `dragon-studio-dog-barking-406629.mp3`
- `dragon-studio-dogs-barking-01-494305.mp3`
- `dragon-studio-droplets-in-a-cave-482871.mp3`
- `dragon-studio-explosion-with-debris-494320.mp3`
- `dragon-studio-falling-tree-356127.mp3`
- `dragon-studio-nuclear-explosion-386181.mp3`
- `ezanarini-air-ambience-234180.mp3`
- `floraphonic-exploding-building-1-185114.mp3`
- `floraphonic-exploding-building-2-190092.mp3`
- `fnx_sound-animated-dog-panting-287307.mp3`
- `freesound_community-crowd-screaming-6850.mp3`
- `freesound_community-crowdpanic-6442.mp3`
- `freesound_community-explosion-42132.mp3`
- `freesound_community-falling-rock-105396.mp3`
- `freesound_community-papers-falling-87437.mp3`
- `freesound_community-rain-falling-inside-the-courtyard-34468.mp3`
- `freesound_community-running-in-grass-6237.mp3`
- `freesound_community-running-sounds-6003.mp3`
- `freesound_community-scary-siren-air-raid-tornado-nuke-7010.mp3`
- `freesound_community-tornado-sound-better-quality-68141.mp3`
- `freesound_community-trash-can-falling-41919.mp3`
- `freesound_community-water_flood_enhanced-31196.mp3`
- `mollyroselee-falling-tree-ai-generated-431321.mp3`
- `nastelbom-action-440170.mp3`
- `nastelbom-dramatic-647446.mp3`
- `nastelbom-intense-453507.mp3`
- `nastelbom-thriller-451589.mp3`
- `sound_garage-dogs-growling-3-309525.mp3`
- `soundreality-birds-576540.mp3`
- `spinopel-passing-car-393073.mp3`
- `tanweraman-car-pass-by-337871.mp3`
- `wings_of_freedom-broken-glass-403772.mp3`
- `wings_of_freedom-chicken-sound-402826.mp3`

## Additional archive inspection — mossy photogrammetry branch candidate

Archive: `other model/tree-broken-mossy-branch-pbr-photogrammetry-free.zip`  
Archive SHA: `a627ca4e15c9824d96fca0403e1791d4230dfbac`

The ZIP central directory and local entry headers were parsed from the repository object without modifying the archive. It contains five stored entries:

| Entry | Size | Evidence |
|---|---:|---|
| `source/mossybranchMesh.fbx` | 519,248 bytes | FBX binary header present; FBX SDK/FBX Plugins 2020.3.6 creator string |
| `textures/mossybranch_1001_BaseColor.jpg` | 7,275,798 bytes | Base-color map filename |
| `textures/mossybranch_1001_Normal.jpg` | 9,867,830 bytes | Normal map filename |
| `textures/mossybranch_1001_Roughness.jpg` | 2,955,711 bytes | Roughness map filename |
| `textures/mossybranch_1001_Ao.jpg` | 3,911,573 bytes | Ambient-occlusion map filename |

**Assessment:** this is a more promising semi-realistic branch candidate than the procedural fallback because the archive demonstrably includes a mesh file and separate PBR texture maps. The filename and archive layout do not prove the mesh's topology, UV quality, scale, texture resolution, material-slot assignments, collision suitability, or visual quality.

**Additional binary-header inspection:** the FBX binary string table contains mesh-related records for `Geometry`, `Vertices`, `PolygonVertexIndex`, `LayerElementNormal`, `LayerElementUV`, and `LayerElementMaterial`. This supports that the file contains mesh geometry and normal/UV/material layer data, but it does not establish polygon count, manifold topology, UV seam quality, or whether the mesh is one clean connected asset. No skin/deformer/cluster strings were found, which is consistent with a static prop rather than a rigged character.

All four JPEG maps were independently read for their image headers and are **4096 × 4096**:
- Base Color: 7,275,798 bytes, 3 channels.
- Normal: 9,867,830 bytes, 3 channels.
- Roughness: 2,955,711 bytes, 1 channel.
- Ambient Occlusion: 3,911,573 bytes, 3 channels.

These dimensions and channel counts are verified from the JPEG headers; the maps have not been visually inspected, and the archive has not been extracted into Blender or imported into Godot.

**Not approved for integration yet:** the FBX geometry has not been opened in Blender, the four textures have not been visually inspected or mapped, and no licence/readme was present among the five archive entries. The source page and licence terms still need independent verification before redistribution or commercial use. Godot FBX import and in-engine shading also remain untested.

The archive remains preserved at its original path. Do not replace the reusable crawl obstacle with this asset until geometry, texture mapping, scale, licensing and Godot import are checked.
