extends RefCounted
# Saraban — the open village: terrain, winding alleys, courtyard houses with
# furnished interiors, the sabaat, the bathing house, Rahman's mansion and well.

const WEST := PI / 2.0
const Props := preload("res://scripts/world/props.gd")

var w
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var pads := []  # [center, half size, height]

func mat(tex: String, tint := Color.WHITE, scale := 0.4) -> StandardMaterial3D:
	return w.Kit.pbr(tex, tint, scale)

func mud(shade := 1.0) -> StandardMaterial3D:
	return mat("adobe_wall", Color(1.05, 0.8, 0.56) * Color(shade, shade, shade), 0.55)

func stone(tint := Color(0.8, 0.72, 0.65)) -> StandardMaterial3D:
	return mat("stone_wall", tint, 0.5)

func brick(tint := Color(1.0, 0.82, 0.62)) -> StandardMaterial3D:
	return mat("old_brick", tint, 0.5)

func wood(tint := Color(0.7, 0.55, 0.42)) -> StandardMaterial3D:
	return mat("aged_wood", tint, 0.8)

func height(x: float, z: float) -> float:
	var y := noise.get_noise_2d(x, z) * 1.1
	for p in pads:
		var d: Vector2 = (Vector2(x, z) - p[0]).abs() - p[1]
		y = lerpf(y, p[2], 1.0 - smoothstep(0.0, 3.0, maxf(d.x, d.y)))
	return y

func solid(parent: Node3D, pos: Vector3, size: Vector3, material: Material, tilt := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	w.Kit.block(body, Vector3.ZERO, size, material)
	body.position = pos
	body.rotation.z = tilt
	parent.add_child(body)
	return body

# A flat strip that follows the terrain between path points (cobbled lanes, channels).
func ribbon(points: Array, half_w: float, y_off: float, material: Material, cull_off := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left: Array = []
	var right: Array = []
	for i in points.size():
		var p: Vector2 = points[i]
		var prev: Vector2 = points[maxi(i - 1, 0)]
		var next: Vector2 = points[mini(i + 1, points.size() - 1)]
		var t := (next - prev)
		if t.length() < 0.0001:
			t = Vector2(0, 1)
		t = t.normalized()
		var n := Vector2(-t.y, t.x)
		var l := p + n * half_w
		var r := p - n * half_w
		left.append(Vector3(l.x, height(l.x, l.y) + y_off, l.y))
		right.append(Vector3(r.x, height(r.x, r.y) + y_off, r.y))
	for i in points.size() - 1:
		var a: Vector3 = left[i]
		var b: Vector3 = left[i + 1]
		var c: Vector3 = right[i]
		var d: Vector3 = right[i + 1]
		# upward normals, both windings so the strip faces up under any cull mode
		for v in [a, b, c, c, b, a, b, d, c, c, d, b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	w.world.add_child(mi)
	return mi

func door(parent: Node3D, pos: Vector3, lock := "") -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos + Vector3(-0.65, 0, 0)
	parent.add_child(pivot)
	var leaf: Interactable = w.InteractableScript.new()
	leaf.position = Vector3(0.65, 1.1, 0)
	leaf.prompt = "باز کردن در"
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.28, 2.2, 0.1)
	leaf.add_child(shape)
	var woodmat := wood(Color(0.62, 0.48, 0.36))
	w.Kit.block(leaf, Vector3.ZERO, shape.shape.size, woodmat)
	for y in [-0.7, 0.0, 0.7]:
		w.Kit.block(leaf, Vector3(0, y, 0), Vector3(1.28, 0.08, 0.16), woodmat)
	# simple door handle
	w.Kit.block(leaf, Vector3(0.45 * 1.0, 0, 0.07), Vector3(0.06, 0.06, 0.06), w.Kit.flat(Color(0.25, 0.2, 0.12)))
	pivot.add_child(leaf)
	leaf.used.connect(func():
		if lock and lock not in w.found:
			w.read("در قفل است. کلیدش پیش بی‌بی سکینه است.")
			sfx("doors/door_locked.ogg", leaf.global_position)
			return
		var open := pivot.rotation.y < 0.5
		leaf.prompt = "بستن در" if open else "باز کردن در"
		pivot.create_tween().tween_property(pivot, "rotation:y", 1.8 if open else 0.0, 0.8).set_trans(Tween.TRANS_SINE)
		sfx("doors/door_open.ogg" if open else "doors/door_close.ogg", leaf.global_position, -4.0))
	return pivot

func sfx(rel: String, pos: Vector3, vol := 0.0) -> void:
	if w and w.main and w.main.audio:
		w.main.audio.play_at(rel, pos, vol)

# ---------------------------------------------------------------- houses

# Local +z is the front. Returns the house root so interiors can be dressed.
func house(at: Vector2, yaw: float, width: float, depth: float, tall: float, roof := true, lift := 0.0, lock := "") -> Node3D:
	var h := Node3D.new()
	h.position = Vector3(at.x, height(at.x, at.y) + 0.03 + lift, at.y)
	h.rotation.y = yaw
	w.world.add_child(h)
	var wall := mud(rng.randf_range(0.82, 1.1))
	solid(h, Vector3(0, tall / 2 - 0.3, -depth / 2), Vector3(width, tall + 0.6, 0.4), wall)
	for s in [-1.0, 1.0]:
		solid(h, Vector3(s * width / 2, tall / 2 - 0.3, 0), Vector3(0.4, tall + 0.6, depth + 0.4), wall)
		var part := (width - 1.3) / 2
		solid(h, Vector3(s * (0.65 + part / 2), tall / 2 - 0.3, depth / 2), Vector3(part, tall + 0.6, 0.4), wall)
		solid(h, Vector3(s * 0.8, 1.2, depth / 2 + 0.05), Vector3(0.3, 2.4, 0.5), brick())
	solid(h, Vector3(0, (tall + 2.25) / 2, depth / 2), Vector3(1.3, tall - 2.25, 0.4), wall)
	w.Kit.arch(h, depth / 2 + 0.1, 1.9, 2.2, 0.55, brick(), 0.55)
	door(h, Vector3(0, 0, depth / 2), lock)
	# a small wood-framed window beside the entrance
	if width > 4.2:
		var wx := width / 2.0 - 1.05
		var beamw := wood()
		w.Kit.block(h, Vector3(wx, 1.75, depth / 2 + 0.05), Vector3(0.68, 0.86, 0.06), w.Kit.flat(Color(0.012, 0.01, 0.008)))
		for by in [1.75 - 0.46, 1.75 + 0.46]:
			w.Kit.block(h, Vector3(wx, by, depth / 2 + 0.1), Vector3(0.86, 0.12, 0.16), beamw)
		for bx in [wx - 0.4, wx + 0.4]:
			w.Kit.block(h, Vector3(bx, 1.75, depth / 2 + 0.1), Vector3(0.12, 0.86, 0.16), beamw)
		w.Kit.block(h, Vector3(wx, 1.75, depth / 2 + 0.1), Vector3(0.05, 0.86, 0.1), beamw)
		w.Kit.block(h, Vector3(wx, 1.75, depth / 2 + 0.1), Vector3(0.68, 0.05, 0.1), beamw)
		# a worn wooden lintel over the door
		w.Kit.block(h, Vector3(0, 2.28, depth / 2 + 0.2), Vector3(1.9, 0.14, 0.3), beamw)
		# some windows still hold a dim warm light from inside
		if rng.randf() < 0.4:
			w.Kit.block(h, Vector3(wx, 1.75, depth / 2 + 0.085), Vector3(0.58, 0.76, 0.012), w.glow(Color(0.8, 0.45, 0.2)))
			w.lamp(h.to_global(Vector3(wx, 1.8, depth / 2 + 0.5)), Color(1.0, 0.6, 0.3), 3.0)
	for i in int(width):
		w.Kit.block(h, Vector3(-width / 2 + i + 0.5, tall + 0.1, depth / 2), Vector3(0.7, rng.randf_range(0.15, 0.45), 0.5), wall)
	# floor
	w.Kit.block(h, Vector3(0, 0.02, 0), Vector3(width - 0.4, 0.02, depth - 0.4), mat("old_brick", Color(0.7, 0.55, 0.45)))
	if roof:
		solid(h, Vector3(0, tall, 0), Vector3(width, 0.25, depth), wall)
		w.Kit.block(h, Vector3(0, 0.05, 0), Vector3(width * 0.5, 0.02, depth * 0.55), w.Kit.surface(Color(0.4, 0.07, 0.06), 8, 8))
		var beam := wood()
		for y in [0.9, 1.6]:
			w.Kit.block(h, Vector3(-width / 2 + 0.4, y, -0.3), Vector3(0.35, 0.06, depth * 0.5), beam)
		for i in 3:
			w.Kit.cylinder(h, Vector3(width / 2 - 0.6, 0.3, -depth / 2 + 0.6 + i * 0.5), 0.1, 0.22, 0.6, mud(0.7))
		for i in range(1, int(width / 1.2)):
			w.Kit.block(h, Vector3(-width / 2 + i * 1.2, tall - 0.2, 0), Vector3(0.14, 0.14, depth), beam)
		w.lamp(h.to_global(Vector3(0, tall - 0.6, 0)), Color(1.0, 0.6, 0.3), 4.5)
	return h

# A warm hanging lamp: small glowing lantern model + point light.
func lantern(parent: Node3D, local_pos: Vector3, color := Color(1.0, 0.62, 0.32), light_range := 5.0, with_model := true) -> void:
	if with_model:
		w.Kit.prop(parent, "lantern", local_pos, 0.0, 0.9)
		w.Kit.mesh(parent, _glow_orb(), local_pos + Vector3(0, 0.06, 0), w.glow(color))
	var l: OmniLight3D = w.lamp(parent.to_global(local_pos + Vector3(0, 0.1, 0)), color, light_range)
	l.set_meta("base", 1.25)

func _glow_orb() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	return s

# ---------------------------------------------------------------- village walls

func wall_line(points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var n := int(ceil(a.distance_to(b) / 2.0))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var tall := rng.randf_range(2.2, 3.4)
			var seg := solid(w.world, Vector3(p.x, height(p.x, p.y) + tall / 2 - 0.4, p.y), Vector3(a.distance_to(b) / n + 0.15, tall, rng.randf_range(0.5, 0.7)), mud(rng.randf_range(0.75, 1.05)))
			seg.rotation.y = -(b - a).angle()
			w.Kit.block(seg, Vector3(0, -tall / 2 + 0.55, 0), Vector3(a.distance_to(b) / n + 0.2, 0.5, 0.82), stone())
			if k % 2 == 0:
				w.Kit.block(seg, Vector3(0, tall / 2 - 0.45, 0), Vector3(0.16, 0.16, 1.05), wood())

func ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-28, 28):
		for j in range(-36, 36):
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.add_vertex(Vector3(i + c.x, height(i + c.x, j + c.y), j + c.y))
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	w.Kit.mesh(body, mesh, Vector3.ZERO, mat("dry_earth", Color(0.95, 0.8, 0.62), 0.3))
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	w.world.add_child(body)

# ---------------------------------------------------------------- dressing

# Furnish a house interior. All positions are local to the house node.
func dress(h: Node3D, kind: String, width: float, depth: float) -> void:
	Kit_prop(h, "lantern", Vector3(width / 2 - 0.75, 1.7, -depth / 2 + 0.75), 0.0, 0.8)
	match kind:
		"table":
			Kit_prop(h, "table", Vector3(-0.7, 0.0, -0.6), 0.3, 1.0)
			Kit_prop(h, "chair", Vector3(0.35, 0.0, -0.5), -1.2, 1.0)
			Kit_prop(h, "pot", Vector3(-width / 2 + 0.8, 0.0, -depth / 2 + 0.8), 0.4, 1.0)
			Kit_prop(h, "vase", Vector3(width / 2 - 0.6, 0.0, -depth / 2 + 0.9), 1.0, 0.9)
		"cabinet":
			Kit_prop(h, "cabinet", Vector3(-width / 2 + 0.9, 0.0, -depth / 2 + 0.4), 0.0, 0.9)
			Kit_prop(h, "teapot", Vector3(-width / 2 + 0.9, 0.9, -depth / 2 + 0.45), 0.6, 1.0)
			Kit_prop(h, "crate", Vector3(width / 2 - 0.8, 0.0, -depth / 2 + 0.7), 0.4, 1.0)
			Kit_prop(h, "pot", Vector3(0.9, 0.0, -depth / 2 + 0.7), 0.0, 0.9)
		"chest":
			Kit_prop(h, "chest", Vector3(-width / 2 + 0.9, 0.0, -depth / 2 + 0.6), 0.1, 1.0)
			Kit_prop(h, "barrel", Vector3(width / 2 - 0.7, 0.0, -depth / 2 + 0.8), 0.2, 0.9)
			Kit_prop(h, "vase", Vector3(width / 2 - 1.5, 0.0, -depth / 2 + 0.6), 0.0, 0.8)
		"storage":
			Kit_prop(h, "barrel", Vector3(-width / 2 + 0.9, 0.0, -depth / 2 + 0.9), 0.0, 1.0)
			Kit_prop(h, "barrel", Vector3(-width / 2 + 1.5, 0.0, -depth / 2 + 0.4), 0.5, 0.9)
			Kit_prop(h, "crate", Vector3(width / 2 - 0.9, 0.0, -depth / 2 + 0.7), 0.2, 1.0)
			Kit_prop(h, "crate", Vector3(width / 2 - 0.8, 0.55, -depth / 2 + 0.7), 0.6, 0.7)
		"ruin":
			Kit_prop(h, "dead_tree", Vector3(0.5, 0.0, -0.6), 0.4, 0.9)
		"sakineh":
			Kit_prop(h, "pot", Vector3(-width / 2 + 0.8, 0.0, -depth / 2 + 0.7), 0.0, 1.0)
			Kit_prop(h, "teapot", Vector3(-0.6, 0.0, -1.4), 0.0, 1.0)
			Kit_prop(h, "vase", Vector3(width / 2 - 0.7, 0.0, -depth / 2 + 0.7), 0.2, 1.0)
		"rich":
			Kit_prop(h, "table", Vector3(1.4, 0.0, 0.4), -0.2, 1.05)
			Kit_prop(h, "cabinet", Vector3(-width / 2 + 0.9, 0.0, -depth / 2 + 0.4), 0.0, 0.95)
			Kit_prop(h, "chair", Vector3(2.2, 0.0, 0.5), 2.2, 1.0)
			Kit_prop(h, "vase", Vector3(-width / 2 + 1.9, 0.0, -depth / 2 + 0.6), 0.0, 1.0)
			Kit_prop(h, "crate", Vector3(width / 2 - 0.8, 0.0, -depth / 2 + 0.8), 0.1, 0.9)

func Kit_prop(parent: Node, role: String, pos: Vector3, yaw := 0.0, scl := 1.0) -> Node3D:
	return w.Kit.prop(parent, role, pos, yaw, scl)

# ---------------------------------------------------------------- build

func build(owner) -> void:
	w = owner
	rng.seed = 7
	noise.seed = 3
	noise.frequency = 0.06
	var spots := [
		[Vector2(-10, 19), Vector2(3, 3)], [Vector2(10, 14), Vector2(3, 3)], [Vector2(11, 1), Vector2(3, 3)],
		[Vector2(-10, -3), Vector2(3, 3.5)], [Vector2(15, -13), Vector2(10, 10)], [Vector2(-12, -18), Vector2(3, 3)],
		[Vector2(0, -29), Vector2(5, 4)], [Vector2(-15, 9), Vector2(3, 3)], [Vector2(19, 3), Vector2(3, 3)]
	]
	for s in spots:
		s.append(noise.get_noise_2d(s[0].x, s[0].y) * 0.6 + 0.2)
	pads = spots
	ground()

	# --- ordinary houses with furnishings
	var h1 := house(Vector2(-10, 19), WEST, 5, 5, 3.0)
	dress(h1, "table", 5, 5)
	var h2 := house(Vector2(10, 14), -WEST, 5, 5, 2.8)
	dress(h2, "cabinet", 5, 5)
	var h3 := house(Vector2(11, 1), -WEST, 4.6, 5, 3.3)
	dress(h3, "chest", 4.6, 5)
	var sak := house(Vector2(-10, -3), WEST + 0.1, 6, 5, 3.1)
	dress(sak, "sakineh", 6, 5)
	var store := house(Vector2(-12, -18), WEST - 0.15, 5, 5, 3.6)
	dress(store, "storage", 5, 5)
	var west_house := house(Vector2(-15, 9), WEST, 4.6, 4.6, 3.0)
	dress(west_house, "cabinet", 4.6, 4.6)
	var east_house := house(Vector2(19, 3), -WEST, 4.6, 4.6, 3.1)
	dress(east_house, "table", 4.6, 4.6)

	# --- a ruined roofless room for atmosphere
	var ruin := Node3D.new()
	ruin.position = Vector3(4.0, height(4.0, 6.5), 6.5)
	ruin.rotation.y = 0.35
	w.world.add_child(ruin)
	for s in [-1.0, 1.0]:
		solid(ruin, Vector3(s * 2.3, 0.9, 0), Vector3(0.4, 2.4, 4.6), mud(0.8))
	solid(ruin, Vector3(0, 0.9, -2.3), Vector3(4.8, 2.4, 0.4), mud(0.82))
	dress(ruin, "ruin", 4.6, 4.6)

	wall_line([Vector2(-7, 33), Vector2(-9, 24), Vector2(-7, 22)])
	wall_line([Vector2(7, 33), Vector2(6, 24), Vector2(8, 18)])
	wall_line([Vector2(-7, 16), Vector2(-4, 10), Vector2(-8, 4), Vector2(-7, 1)])
	wall_line([Vector2(8, 10), Vector2(5, 6), Vector2(8, 4)])
	wall_line([Vector2(-7, -7), Vector2(-4, -12), Vector2(-9, -15)])
	wall_line([Vector2(-9, -21), Vector2(-6, -25), Vector2(-5, -28)])
	wall_line([Vector2(-27, -35), Vector2(-25, 0), Vector2(-27, 35), Vector2(27, 35), Vector2(25, 0), Vector2(27, -35), Vector2(-27, -35)])

	# Sabaat: covered passages over the street.
	for p in [Vector2(0, 7), Vector2(-1, -10)]:
		var y := height(p.x, p.y)
		var sab := Node3D.new()
		sab.position = Vector3(p.x, y, p.y)
		w.world.add_child(sab)
		for z in [-1.5, 0.0, 1.5]:
			w.Kit.arch(sab, z, 7.0, 2.1, 1.3, brick())
		solid(sab, Vector3(0, 3.75, 0), Vector3(7, 0.4, 3.6), mud(0.8))
		w.lamp(sab.position + Vector3(2.6, 2.3, 0), Color(1.0, 0.6, 0.3), 7.0)

	# The cobbled lane, the winding water channel (jub) and its stone curbs.
	var lane_pts: Array = []
	var chan_pts: Array = []
	for z in range(-26, 33):
		var cx := sin((float(z) - 0.5) * 0.17) * 2.0 + 2.3
		chan_pts.append(Vector2(cx, float(z)))
		lane_pts.append(Vector2(cx - 1.85, float(z)))
	ribbon(lane_pts, 1.5, 0.035, mat("cobble_path", Color(0.64, 0.57, 0.48), 0.42), false)
	ribbon(chan_pts, 0.27, 0.085, w.Kit.water(), false)
	for side in [-1.0, 1.0]:
		var curb: Array = []
		for cpt in chan_pts:
			curb.append(Vector2(cpt.x + side * 0.33, cpt.y))
		ribbon(curb, 0.09, 0.12, mat("stone_wall", Color(0.72, 0.68, 0.62), 0.55), false)

	# Side lanes from the main street to each door.
	var side_lanes := [
		[[-0.75, 19.0], [-3.6, 19.2], [-7.1, 19.0]],
		[[1.85, 14.0], [4.6, 14.1], [7.1, 14.0]],
		[[0.9, 1.0], [4.5, 0.8], [8.3, 1.0]],
		[[-0.3, -3.0], [-3.6, -2.9], [-7.0, -3.0]],
		[[-0.9, -13.0], [2.6, -13.0], [5.7, -13.0]],
		[[0.8, -18.0], [-4.0, -17.9], [-9.0, -18.0]],
		[[1.1, 9.0], [-4.0, 9.2], [-11.9, 9.0]],
		[[1.7, 3.0], [9.0, 3.1], [16.0, 3.0]],
		[[0.9, -17.0], [5.0, -17.4], [9.5, -17.6]],
		[[-1.0, -8.5], [4.2, -8.9], [9.5, -8.6]]
	]
	for sl in side_lanes:
		var pts: Array = []
		for q in sl:
			pts.append(Vector2(q[0], q[1]))
		ribbon(pts, 0.78, 0.032, mat("cobble_path", Color(0.58, 0.52, 0.45), 0.42), false)
	# the last stretch down to the bathhouse door
	ribbon([Vector2(0.4, -22.0), Vector2(0.1, -25.0), Vector2(0.0, -27.2)], 1.25, 0.032, mat("cobble_path", Color(0.6, 0.54, 0.46), 0.42), false)

	# Lane lanterns (warm, flickering).
	for p in [Vector2(-4.6, 25), Vector2(5.2, 17), Vector2(-4.2, 12), Vector2(6.6, 3), Vector2(-3.8, -3),
			Vector2(6.0, -8), Vector2(-2.5, -16), Vector2(4.4, -24), Vector2(-1.0, 31)]:
		var y := height(p.x, p.y)
		w.Kit.block(w.world, Vector3(p.x, y + 1.55, p.y), Vector3(0.16, 0.5, 0.16), wood())
		var l: OmniLight3D = w.lamp(Vector3(p.x, y + 2.0, p.y), Color(1.0, 0.62, 0.32), 6.5)
		l.set_meta("base", 1.2)
		w.Kit.mesh(w.world, _glow_orb(), Vector3(p.x, y + 1.86, p.y), w.glow(Color(1.0, 0.62, 0.32)))
		Kit_prop(w.world, "lantern", Vector3(p.x, y + 1.82, p.y), 0.0, 0.75)

	# Scattered props in the alleys: pots, baskets, fallen crates.
	var alley_props := [
		["pot", Vector3(-7.4, 0, 20.5), 0.4, 1.0], ["barrel", Vector3(8.4, 0, 13.2), 0.0, 1.0],
		["crate", Vector3(-6.8, 0, 9.6), 0.7, 0.9], ["vase", Vector3(8.9, 0, 4.0), 0.2, 1.0],
		["pot", Vector3(-8.3, 0, -1.0), 1.0, 1.1], ["barrel", Vector3(-10.6, 0, -15.8), 0.0, 1.0],
		["crate", Vector3(8.6, 0, -19.0), 0.4, 1.0], ["shrub", Vector3(6.4, 0, 21.0), 0.0, 1.0],
		["shrub", Vector3(-6.2, 0, 15.5), 0.8, 1.1], ["dead_tree", Vector3(-14.5, 0, 15.8), 0.6, 1.0],
		["shrub", Vector3(9.9, 0, -26.0), 0.3, 1.0], ["barrel", Vector3(4.0, 0, -27.2), 0.0, 0.9]
	]
	for ap in alley_props:
		var apx: float = ap[1].x
		var apz: float = ap[1].z
		Kit_prop(w.world, ap[0], Vector3(apx, height(apx, apz), apz), ap[2], ap[3])

	# --- The bathhouse (exterior only; interior is its own chapter)
	var by := height(0, -29)
	solid(w.world, Vector3(0, by + 1.7, -30), Vector3(10, 4, 6), brick(Color(0.85, 0.7, 0.55)))
	for x in [-2.7, 0.0, 2.7]:
		var dome := SphereMesh.new()
		dome.radius = 1.6 if x == 0.0 else 1.2
		dome.height = dome.radius
		dome.is_hemisphere = true
		w.Kit.mesh(w.world, dome, Vector3(x, by + 3.7, -30), mud(0.9))
	w.Kit.arch(w.world, -26.9, 3.0, by + 2.4, 1.1, mat("cobble_path"))
	var dark: StandardMaterial3D = w.glow(Color(0.01, 0.01, 0.02))
	for hh in [h2, sak, h1]:
		w.Kit.badgir(hh, Vector3(-1.4, 3.0, -1.4), mud(), dark)
	w.lamp(Vector3(0, by + 2.5, -26.0), Color(0.55, 0.7, 1.0), 7.0)

	# Ramp to a rooftop.
	var top := h3.position.y + 3.4
	var low := height(11, 8.5)
	var ramp := solid(w.world, Vector3(11, (top + low) / 2 - 0.1, 7.0), Vector3(Vector2(7, top - low).length(), 0.2, 1.4), mud(), -atan2(top - low, 7.0))
	ramp.rotation.y = -WEST
	ramp.rotation.z = atan2(top - low, 7.0)

	build_rahman_house(sak)

	# Moonlight.
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.8, 0.6, 0)
	moon.light_color = Color(0.72, 0.62, 0.78)
	moon.light_energy = 0.95
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	w.world.add_child(moon)

	w.dust(Vector3(14, 1.2, 20), 120)

	# Spawn point.
	w.player.position = Vector3(0, height(0, 29) + 1.0, 29)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0
	if w.spawn == "bath":
		w.player.position = Vector3(0, height(0, -25) + 1.0, -25)

	# --- story objects in the village
	_build_village_story(sak, by)

	w.shot_spots[1] = [
		[Vector3(0, 1.25, 29), Vector3(0, 2.2, 0)],
		[Vector3(-0.6, 1.5, 14), Vector3(0.6, 2.2, 2)],
		[Vector3(9.5, 1.6, -3.0), Vector3(20.5, 2.2, -13.0)],
		[main_hall.to_global(Vector3(0, 1.4, 1.6)), main_hall.to_global(Vector3(-1.5, 0.9, -1.6))],
		[upper.to_global(Vector3(0.5, 1.4, 1.0)), upper.to_global(Vector3(2.4, 0.5, -0.8))],
		[sak.to_global(Vector3(0, 1.45, 1.9)), sak.to_global(Vector3(0.4, 1.1, -1.2))],
		[Vector3(-4, 9.0, 20.0), Vector3(5, 1.0, -14.0)]
	]

# Rahman's mansion: courtyard, hall, upper room, guest room, locked well shed.
var main_hall: Node3D
var upper: Node3D
var guest: Node3D
var well: Node3D

func build_rahman_house(sak: Node3D) -> void:
	house(Vector2(15, -13), -WEST, 18, 18, 3.6, false)
	main_hall = house(Vector2(20.5, -13), -WEST, 9, 6, 3.0)
	upper = house(Vector2(21.5, -13), -WEST, 9, 4, 2.9, true, 3.12)
	guest = house(Vector2(10, -6.5), PI, 5, 4, 3.0)
	well = house(Vector2(10, -19.5), 0, 5, 4, 3.0, true, 0.0, "key")
	var base := main_hall.position.y

	var stairs := solid(w.world, Vector3(16.8, base + 1.47, -7.4), Vector3(6.15, 0.2, 1.4), mat("aged_wood"))
	stairs.rotation = Vector3(0, WEST, atan2(3.12, 5.2))
	solid(w.world, Vector3(17.0, base + 3.03, -10.8), Vector3(1.8, 0.2, 1.7), mat("aged_wood"))

	# courtyard howz (basin)
	var howz := Vector3(12.5, base, -13.5)
	for s in [-1.0, 1.0]:
		solid(w.world, howz + Vector3(s * 1.6, 0.2, 0), Vector3(0.3, 0.5, 3.5), stone())
		solid(w.world, howz + Vector3(0, 0.2, s * 1.6), Vector3(2.9, 0.5, 0.3), stone())
	w.use("basin", howz + Vector3(0, 0.2, 0), Vector3(2.9, 0.05, 2.9), Color.BLACK, "نگاه کردن به حوض", func(): w.listen("basin", "در آب حوض، پنجره‌ی طبقه‌ی بالا روشن است؛ اما آن بالا تاریک است."))
	w.items["basin"].get_child(0).material_override = w.Kit.water()

	# courtyard props
	Kit_prop(w.world, "dead_tree", Vector3(13.4, base, -11.4), 0.6, 1.1)
	Kit_prop(w.world, "pot", Vector3(11.0, base, -17.6), 0.0, 1.1)
	Kit_prop(w.world, "vase", Vector3(17.4, base, -18.6), 0.2, 1.0)
	Kit_prop(w.world, "table", Vector3(17.8, base, -17.4), 0.4, 1.0)
	Kit_prop(w.world, "chair", Vector3(17.6, base, -16.4), 2.6, 1.0)

	# main hall interior dressing
	Kit_prop(main_hall, "table", Vector3(-2.6, 0.0, -1.6), 0.2, 1.05)
	Kit_prop(main_hall, "chair", Vector3(-2.6, 0.0, -0.6), 0.0, 1.0)
	Kit_prop(main_hall, "cabinet", Vector3(3.1, 0.0, -2.4), PI, 0.95)
	Kit_prop(main_hall, "crate", Vector3(2.4, 0.0, -2.5), 0.1, 0.9)
	Kit_prop(main_hall, "vase", Vector3(-4.0, 0.0, -2.4), 0.0, 1.0)
	w.Kit.prop(main_hall, "lantern", Vector3(-4.0, 2.1, 2.2), 0.0, 0.85)

	# upper room: bed, photo, cabinet
	Kit_prop(upper, "cabinet", Vector3(3.4, 0.0, -1.55), PI, 0.85)
	w.Kit.block(upper, Vector3(2.8, 0.2, -0.5), Vector3(1.2, 0.12, 2.2), w.Kit.surface(Color(0.4, 0.08, 0.07), 8, 8))

	# guest room: rug + table
	Kit_prop(guest, "table", Vector3(0.9, 0.0, -0.9), 0.2, 1.0)
	Kit_prop(guest, "chair", Vector3(-0.6, 0.0, -0.8), 0.4, 1.0)
	Kit_prop(guest, "pot", Vector3(1.7, 0.0, -1.3), 0.0, 0.9)

	# --- story items
	# book 1 on the hall table
	w.note("book1", main_hall.to_global(Vector3(-2.6, 0.9, -1.6)), Vector3(0.42, 0.08, 0.32), "خواندن دفترچه",
		"«اگر برگشتی، به حمام نرو.\nمخصوصاً اگر صدای آب را شنیدی.»\n\n— رحمـان")
	# photo upstairs
	w.pickup_item("photo", upper.to_global(Vector3(-3.0, 1.0, -0.4)), Vector3(0.34, 0.4, 0.08), "برداشتن عکس",
		"پشت عکس، با خط مادر: «پیش از آنکه آب فراموش کند.»")
	# tape 1 in the guest room
	w.pickup_item("tape1", guest.to_global(Vector3(0.9, 0.95, -0.9)), Vector3(0.3, 0.07, 0.2), "برداشتن نوار مریم",
		"صدای خش‌دار نوار:\n«رحمان، تو قول داده بودی دیگر آب را باز نکنی.\nمن هنوز صدایشان را می‌شنوم... هنوز صدای بچه‌ها را می‌شنوم.»")
	# the rusty key in the hall cabinet
	w.pickup_item("key", main_hall.to_global(Vector3(3.1, 1.2, -2.35)), Vector3(0.3, 0.12, 0.2), "برداشتن کلید زنگ‌زده",
		"کلیدی زنگ‌زده به شکل عصا. روی آن با میخ خراشیده شده:\n«حمام — اتاق سرویس»")
	# checkpoint: sleeping on the upper floor
	w.use("bed", upper.to_global(Vector3(2.8, 0.46, -1.2)), Vector3(0.9, 0.2, 0.45), Color(0.8, 0.75, 0.65), "خوابیدن و ذخیره‌ی بازی", func():
		w.minutes = fmod(w.minutes + 180.0, 1440.0)
		w.save_game()
		w.read("چند ساعت خوابیدی. بازی ذخیره شد."))
	# the well shed leading down into the qanat
	w.use("qanat", well.to_global(Vector3(0, 0.2, -0.8)), Vector3(1.6, 0.25, 1.6), Color(0.01, 0.01, 0.015), "پایین رفتن به قنات", func():
		if "book2" in w.found:
			w.goto(3)
		else:
			w.read("پیش از پایین رفتن، باید رازِ حمام را بفهمی."))
	w.items["qanat"].get_child(0).material_override = w.Kit.water()

func _build_village_story(sak: Node3D, by: float) -> void:
	# Bi Bi Sakineh sitting in her room
	var sek: Node3D = Props.sekine(w.world)
	sek.position = sak.to_global(Vector3(0.4, 0.62, -1.2))
	sek.rotation.y = PI * 0.9
	w.use("sekine", sak.to_global(Vector3(0.4, 1.0, -1.2)), Vector3(0.7, 1.4, 0.6), Color(0.08, 0.07, 0.1), "حرف زدن با بی‌بی سکینه", w.talk)
	w.items["sekine"].get_child(0).hide()
	# the bathhouse door
	w.use("bath_door", Vector3(0, by + 1.15, -26.9), Vector3(1.3, 2.3, 0.15), Color(0.28, 0.15, 0.07), "ورود به حمام", func():
		if "key" not in w.found:
			w.read("در حمام با قفل زنگ‌زده بسته شده است. کلید اتاق سرویس کجاست؟")
			sfx("doors/door_locked.ogg", Vector3(0, by + 1.2, -26.9))
		elif "sekine" not in w.found:
			w.read("پیش از وارد شدن، باید بدانی در حمام چه گذشته است. با بی‌بی سکینه حرف بزن.")
		else:
			w.goto(2))
