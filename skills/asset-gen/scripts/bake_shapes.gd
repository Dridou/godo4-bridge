extends SceneTree
## Bakes CSG recipes into static meshes, and previews them when not headless.
## godot --headless --path . --script res://tools/bake_shapes.gd -- res://tools/recipes res://models
## godot --path . --script res://tools/bake_shapes.gd --write-movie /tmp/shapes.png --resolution 960x480 --quit-after 3 -- <same args>
## A recipe is a .gd with `static func build() -> Dictionary` ({ "mace_metal": csg_root, ... }).
## Each entry becomes <out_dir>/<name>.res (ArrayMesh, CSG materials kept per surface).

var _roots: Dictionary = {}
var _out := "res://models"
var _frame := 0
var _h := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var src: String = args[0] if args.size() > 0 else "res://tools/recipes"
	if args.size() > 1:
		_out = args[1]
	var files: PackedStringArray = [src] if src.ends_with(".gd") else Array(DirAccess.get_files_at(src)).filter(func(f: String) -> bool: return f.ends_with(".gd")).map(func(f: String) -> String: return src.path_join(f))
	for f in files:
		var built: Dictionary = (load(f) as GDScript).call("build")
		for k: String in built:
			var wrap := CSGCombiner3D.new()  # bake_static_mesh() ignores the root's own transform
			wrap.add_child(built[k])
			_roots[k] = wrap
			root.add_child(wrap)


func _process(_d: float) -> bool:
	_frame += 1
	if _frame != 2:  # CSG updates during the first frame
		return false
	DirAccess.make_dir_recursive_absolute(_out)
	var x := 0.0
	for k: String in _roots:
		var csg: CSGShape3D = _roots[k]
		var mesh := csg.bake_static_mesh()
		if mesh == null or mesh.get_surface_count() == 0:
			push_error("bake_shapes: %s is empty" % k)
			continue
		var path := _out.path_join(k + ".res")
		if ResourceSaver.save(mesh, path) != OK:
			push_error("bake_shapes: can't save %s" % path)
			continue
		var aabb := mesh.get_aabb()
		print("%s  %d tris  size %s" % [path, _tris(mesh), aabb.size.snapped(Vector3.ONE * 0.01)])
		csg.visible = false
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(x - aabb.position.x, -aabb.position.y, 0)
		x += aabb.size.x + 0.3
		_h = maxf(_h, aabb.size.y)
		root.add_child(mi)
	if DisplayServer.get_name() == "headless":
		quit()
	else:
		_preview(x)
	return false


func _tris(m: ArrayMesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		t += (a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX]).size() / 3
	return t


func _preview(width: float) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.19)
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(maxf(width * 0.55, _h * 1.15), 0.5)  # ortho size = visible height
	root.add_child(cam)
	var c := Vector3(width * 0.5, _h * 0.5, 0)
	cam.look_at_from_position(c + Vector3(0, 1.2, 3), c)
