# THE LAST PETAL — playable foundation

This repository currently contains original Blender assets and downloaded asset archives. This branch adds a Godot 4 project foundation around those existing assets without deleting or overwriting them.

## Open the game

1. Install Godot 4.3 or newer.
2. Install Blender 3.6+ and make sure Godot can find the Blender executable (Editor Settings → Filesystem → Import → Blender).
3. Clone/download this repository.
4. Open the repository folder in Godot and import the project.
5. Press F6/F5 and choose **Begin Journey**.

## Controls

- WASD / arrows: move
- Mouse: look around
- Shift: run
- E: interact with the flower
- Esc: pause

## Existing assets used

- `dogs/Untitled.blend` — companion dog model (if imported successfully by Godot)
- `tree/Untitled.blend` — forest tree model (if imported successfully)
- `world/Untitled.blend` — world/environment model (if imported successfully)
- `flower/Untitled.blend` — flower asset (optional scene asset)

The scene includes procedural fallbacks so the prototype remains playable if Blender import is not configured. Large ZIP archives in `human/` and `other model/` are preserved as source assets; they are not automatically extracted or instantiated by Godot. Extract and optimize only the assets needed for a level.

## Important production notes

This is a first playable vertical-slice foundation, not a finished AAA game. The repository does not yet contain a complete Godot story project, animation controller, authored levels, dialogue/cutscene system, or optimized game-ready exports for every ZIP archive. The imported Blender files must be checked for scale, orientation, materials, rigging, and performance in Godot. Use GL Compatibility for widest hardware support; switch to Forward+ only after testing the target PC.

## Next development pass

- Inspect and clean the dog and environment Blender scenes; export optimized GLB files.
- Retarget and integrate the human character assets.
- Build the cave, broken bridge, storm, tornado, gang encounter, and ending as authored chapters.
- Add dog animations, audio, cinematic camera work, and checkpoint transitions.
