# Hard-surface props from code (Godot CSG)

Weapons, decor, kit pieces in a Godot project, free and offline. Godot's CSG nodes are the modeler; `scripts/shapes.gd` adds what they lack, `scripts/bake_shapes.gd` turns recipes into static meshes and a preview. Copy both into the project's `res://tools/`.

## Recipe

One `.gd` per prop in `res://tools/recipes/`, returning one CSG tree per material (the scene puts a `material_override` on each, so the user tunes materials in the editor and per-mesh effects like a glow keep working):

```gdscript
const S := preload("res://tools/shapes.gd")

static func build() -> Dictionary:
	var core := CSGCylinder3D.new()
	core.radius = 0.085
	core.height = 0.4
	var flange := PackedVector2Array([Vector2(0.06, -0.17), Vector2(0.24, -0.02), Vector2(0.06, 0.19)])
	var metal := S.group([
		S.at(core, Vector3(0, 1.12, 0)),
		S.at(S.radial(func() -> Node3D: return S.plate(flange, 0.036), 7), Vector3(0, 1.12, 0)),
	])
	var wood := S.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.05, -0.1), Vector2(0.045, 0.95), Vector2(0, 0.95)]))
	return {"mace_metal": metal, "mace_wood": wood}
```

`shapes.gd`: `lathe` (turned profile), `plate` (extruded outline, centred), `crescent` (blade outline), `tube` (round section along points), `radial` (copies around Y), `at` (position + rotation in degrees), `group`, `carve` (subtract). Plain `CSGBox3D`, `CSGCylinder3D`, `CSGSphere3D` and `CSGTorus3D` cover the rest. Build along +Y in meters at final size; turn it in the scene (`rotation.x = -PI/2` points +Y to -Z).

## Bake and look

```bash
godot --headless --path . --script res://tools/bake_shapes.gd -- res://tools/recipes res://models
godot --path . --script res://tools/bake_shapes.gd --write-movie /tmp/shapes.png --resolution 960x480 --quit-after 3 -- res://tools/recipes/mace.gd res://models
```

Each entry becomes `res://models/<name>.res` (prints triangles and size). The second line also renders all of them side by side (read the last frame). Pass one recipe file instead of the folder to rebake only that one. In the scene: a `MeshInstance3D` per entry with `mesh` = the `.res`. Never ship live CSG nodes in game scenes: they rebuild at runtime.

## Traps

- `bake_static_mesh()` ignores the baked node's own transform and returns nothing before the first frame: the bake script wraps each root and waits a frame. Use it rather than baking by hand.
- `CSGPolygon3D` path mode samples every 1 m by default, so a small `tube` came out straight (`tube` sets `path_interval`). Its points are joined straight: pass enough of them for a curve.
- CSG has no bevel or subdivision. `lathe` and `tube` smooth their faces; for real bevels or organic shapes use Blender (SKILL.md).
