# THE LAST PETAL — Asset Forensics Inventory

Audit branch: `ai/the-last-petal-foundation`

This inventory separates facts visible in repository metadata and archive tables from facts that still require Blender, Godot, playback or licence verification.

## Repository-wide inventory

The recursive Git tree currently contains 744 files:

| Type | Count | Notes |
|---|---:|---|
| Godot project | 1 | Godot 4.3 project, Forward+ renderer |
| Godot scenes | 8 | Main menu, prologue and six region scenes |
| GDScript | 18 | Gameplay, world, audio and interaction systems |
| Blender files | 14 | Includes dog, world, tree, flower and explosion assets |
| Blender backup | 1 | `.blend1` backup; preserve original |
| GLB | 1 | `other model/tornado_2.glb` |
| ZIP archives | 38 | 4 under `human/`, 34 under `other model/` |
| MP3 audio | 41 | Sound/music candidates; not all auditioned |
| VDB caches | 617 | Explosion/smoke simulation caches |
| Ember cache | 1 | Explosion package |
| Markdown | 3 | README, world layout, audit docs (this file adds more docs) |

The root `.gitattributes` only enables text normalization. It contains no Git LFS tracking rules. No LFS pointer was identified in the repository inventory.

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
