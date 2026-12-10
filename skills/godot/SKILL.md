---
name: godot
description: Godot 4 + GDScript traps that fail silently, the headless check loop, and capture to frames you can look at. Use when writing or changing a Godot 4 project.
---

# Godot 4 (GDScript)

The user develops in the Godot editor and presses Play. You write the code; they tune by hand. Only the traps you can't infer are below.

## Check loop

Find Godot first: `godot` on PATH, otherwise the project's portable `Godot_v*_console.exe` (on Windows the non-console exe detaches and its output is lost). Wrap every headless call in `timeout`: a fatal error can hang instead of exiting.

1. `godot --headless --import` after asset changes and after adding or renaming a `class_name` (others can't resolve it until then).
2. `godot --headless --check-only --script <file>.gd` on each changed script (exit 1 on parse/type errors). It doesn't load autoloads: a script that names one fails with `Identifier not found: <Autoload>`; check those with step 3.
3. `godot --headless --quit-after 300` runs the main scene; grep the log for `SCRIPT ERROR`. A runtime error aborts only its function: the game keeps running and exits 0. RID/ObjectDB leak warnings on exit are harmless.

In `project.godot`, keep the `config_version` that is there. For 3D: `3d/physics_engine="Jolt Physics"` and a fixed `physics_ticks_per_second`.

## Types are the only compile step

Untyped code fails at runtime, only on the path that runs. Type every declaration and signature. `:=` rejects what the parser can't type: calls on an untyped receiver (`load(...).instantiate()`), `abs`/`clamp`/`lerp`/`min`/`max`, reads from untyped arrays and dictionaries. Annotate (`var s: PackedScene = load(...)`) or use the typed variants (`absf`, `clampf`, `lerpf`, `maxi`).

## Scenes

The user edits scenes in the editor: once a scene exists, change it in place, never regenerate it over their edits. A new scene can be written as `.tscn` text or built by an `extends SceneTree` script run once headless (`godot --headless --script build_x.gd`). A builder's output loses data with no error unless:

- Every node has `owner = root`, but don't recurse into instanced GLB/`.tscn` children (non-empty `scene_file_path`): that inlines their meshes into a 100 MB `.tscn`.
- Node count before `pack()` matches the count after `instantiate()`; save only then.
- `set_script()` comes before setting its `@export`s, or they are dropped.
- No `look_at()` / `global_*` on nodes outside the tree: set local transforms (`Transform3D.looking_at()`).
- Leaf scenes are built first; parents `load()` them (a `preload()` of a missing scene is a parse error).

## Silent failures

- Imported meshes: primitive collision shapes sized from the AABB. `create_trimesh_shape()`/`create_convex_shape()` on them drops to <1 FPS.
- Raycasts miss `ConcavePolygonShape3D` unreliably: use a shape query.
- A procedural mesh needs `SurfaceTool.generate_normals()` to receive shadows. Fix winding instead of `CULL_DISABLED`.
- `MultiMeshInstance3D` with a GLB mesh loses it on save. `material_override` on nodes inside a GLB doesn't serialize.
- A `.gdignore` makes the importer skip that folder silently.
- Damping: `v *= exp(-rate * delta)`, not `v *= 1.0 - drag`.

## Seeing the game

To check how something looks or feels, capture frames and read a few:

```
godot --write-movie captures/frame.png --fixed-fps 30 --quit-after 90 [--script test/shot.gd]
```

Not with `--headless` (it aborts). `--fixed-fps` makes it deterministic. `.avi` instead of `.png` gives a video with sound, no ffmpeg needed. In a capture script, place the camera in `_initialize()` (the first frame renders before `_process`), but `_ready()` of nodes added there runs after and overwrites them. Autoloads: `root.get_node("Name")`. Drive input from the script.

## Trailer

Godot is a video studio too: the movie writer saves one frame per fixed timestep, so render cost never shows and the scene's audio stays in sync. For a trailer, script camera, animation and text on one timeline in a capture script, add voice-over and music from the asset-gen skill on the same timeline, capture to PNG frames, then encode (audio lands beside the frames as `frame.wav`):

```
ffmpeg -y -framerate 30 -i captures/frame%08d.png -i captures/frame.wav -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest captures/trailer.mp4
```
