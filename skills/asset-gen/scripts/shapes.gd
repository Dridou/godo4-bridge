## CSG building blocks for hard-surface props (weapons, decor). Y up; build along +Y.
## const S := preload("res://tools/shapes.gd")
extends RefCounted


## Turned shape (handle, pommel, vase): (radius, y) points spun around Y.
static func lathe(profile: PackedVector2Array, sides := 24, mat: Material = null) -> CSGPolygon3D:
	var n := CSGPolygon3D.new()
	n.polygon = profile
	n.mode = CSGPolygon3D.MODE_SPIN
	n.spin_sides = sides
	n.smooth_faces = true
	n.material = mat
	return n


## Flat piece (flange, blade, guard): XY polygon extruded along Z, centred on Z.
static func plate(poly: PackedVector2Array, thickness: float, mat: Material = null) -> CSGPolygon3D:
	var n := CSGPolygon3D.new()
	n.polygon = poly
	n.depth = thickness
	n.position.z = thickness * 0.5
	n.material = mat
	return n


## Crescent outline (scythe, sickle, claw): base centred on (0,0) and `width` wide, tip at (length, -drop), spine bulging by `bulge`.
static func crescent(length: float, width: float, drop: float, bulge := 0.1, steps := 20) -> PackedVector2Array:
	var spine := PackedVector2Array()
	var edge := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var x := length * t
		var y := -drop * t * t
		spine.append(Vector2(x, y + width * 0.5 * (1.0 - t) + bulge * sin(PI * t)))
		edge.append(Vector2(x, y - width * 0.5 * (1.0 - t) + bulge * 0.3 * sin(PI * t)))
	edge.reverse()
	return spine + edge.slice(1)  # both end on the tip: keep it once


## Round section swept along points (hook, bent bar, rope). Points are joined straight: pass enough of them.
static func tube(points: PackedVector3Array, radius: float, sides := 12, mat: Material = null) -> CSGPolygon3D:
	var n := CSGPolygon3D.new()
	var circle := PackedVector2Array()
	for i in sides:
		circle.append(Vector2.from_angle(TAU * i / sides) * radius)
	n.polygon = circle
	n.mode = CSGPolygon3D.MODE_PATH
	n.path_local = true
	n.path_joined = false
	n.path_interval = radius  # default 1 m skips every point of a small prop
	n.smooth_faces = true
	n.material = mat
	var path := Path3D.new()
	path.name = "Path"
	path.curve = Curve3D.new()
	for p in points:
		path.curve.add_point(p)
	n.add_child(path)
	n.path_node = NodePath("Path")
	return n


## `count` copies of make.call() around Y (flanges, spikes, teeth).
static func radial(make: Callable, count: int, radius := 0.0) -> CSGCombiner3D:
	var root := CSGCombiner3D.new()
	for i in count:
		var a := TAU * i / count
		var n: Node3D = make.call()
		n.rotate_y(a)
		n.position += Vector3(sin(a), 0, cos(a)) * radius
		root.add_child(n)
	return root


## Position (m) and rotation (degrees), returns the node for chaining.
static func at(n: Node3D, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> Node3D:
	n.position += pos
	n.rotation_degrees += rot_deg
	return n


## Union of parts; a part with operation = OPERATION_SUBTRACTION is carved out.
static func group(parts: Array) -> CSGCombiner3D:
	var root := CSGCombiner3D.new()
	for p: Node3D in parts:
		root.add_child(p)
	return root


static func carve(n: CSGShape3D) -> CSGShape3D:
	n.operation = CSGShape3D.OPERATION_SUBTRACTION
	return n

