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

# `gate` is an optional Callable returning a message: while it returns a
# non-empty string the door stays shut and the message is shown instead.
func door(parent: Node3D, pos: Vector3, lock := "", gate := Callable()) -> Node3D:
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
		if gate.is_valid():
			var shut: String = gate.call()
			if shut != "":
				w.read(shut)
				sfx("doors/door_locked.ogg", leaf.global_position)
				return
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
func house(at: Vector2, yaw: float, width: float, depth: float, tall: float, roof := true, lift := 0.0, lock := "", gate := Callable()) -> Node3D:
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
	door(h, Vector3(0, 0, depth / 2), lock, gate)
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
		for j in range(-47, 36):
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
# Model origins are not all at their base: a cabinet's origin sits 0.45 above
# its feet and a crate's 0.17, so those are lifted to stand on the floor.
const LIFT := {"cabinet": 0.45, "crate": 0.17, "chest": 0.01, "dead_tree": 0.33, "shrub": 0.03}

func stand(h: Node3D, role: String, pos: Vector3, yaw := 0.0, scl := 1.0) -> Node3D:
	var p := pos + Vector3(0, LIFT.get(role, 0.0) * scl, 0)
	return Kit_prop(h, role, p, yaw, scl)

func dress(h: Node3D, kind: String, width: float, depth: float) -> void:
	Kit_prop(h, "lantern", Vector3(width / 2 - 0.75, 1.7, -depth / 2 + 0.75), 0.0, 0.8)
	match kind:
		"table":
			stand(h, "table", Vector3(-0.7, 0.0, -0.6), 0.3, 1.0)
			stand(h, "chair", Vector3(0.62, 0.0, -0.55), -1.2, 1.0)
			stand(h, "pot", Vector3(-width / 2 + 0.8, 0.0, -depth / 2 + 0.8), 0.4, 1.0)
			stand(h, "vase", Vector3(width / 2 - 0.6, 0.0, -depth / 2 + 0.9), 1.0, 0.9)
		"cabinet":
			stand(h, "cabinet", Vector3(-width / 2 + 1.1, 0.0, -depth / 2 + 0.72), 0.0, 0.9)
			stand(h, "teapot", Vector3(width / 2 - 1.55, 0.0, -depth / 2 + 0.85), 0.6, 1.0)
			stand(h, "crate", Vector3(width / 2 - 0.85, 0.0, -depth / 2 + 0.72), 0.4, 1.0)
			stand(h, "pot", Vector3(0.6, 0.0, -depth / 2 + 0.7), 0.0, 0.9)
		"chest":
			stand(h, "chest", Vector3(-width / 2 + 1.1, 0.0, -depth / 2 + 0.6), 0.1, 1.0)
			stand(h, "barrel", Vector3(width / 2 - 0.75, 0.0, -depth / 2 + 0.8), 0.2, 0.9)
			stand(h, "vase", Vector3(width / 2 - 1.5, 0.0, -depth / 2 + 0.6), 0.0, 0.8)
		"storage":
			stand(h, "barrel", Vector3(-width / 2 + 0.9, 0.0, -depth / 2 + 0.9), 0.0, 1.0)
			stand(h, "barrel", Vector3(-width / 2 + 1.5, 0.0, -depth / 2 + 0.82), 0.5, 0.9)
			stand(h, "crate", Vector3(width / 2 - 0.9, 0.0, -depth / 2 + 0.75), 0.2, 1.0)
			stand(h, "crate", Vector3(width / 2 - 0.9, 0.60, -depth / 2 + 0.75), 0.6, 0.7)
		"ruin":
			stand(h, "dead_tree", Vector3(0.0, 0.0, -1.2), 0.0, 0.9)
		"sakineh":
			stand(h, "pot", Vector3(-width / 2 + 0.8, 0.0, -depth / 2 + 0.7), 0.0, 1.0)
			stand(h, "teapot", Vector3(-0.6, 0.0, -1.4), 0.0, 1.0)
			stand(h, "vase", Vector3(width / 2 - 0.55, 0.0, -depth / 2 + 1.65), 0.2, 1.0)
		"rich":
			stand(h, "table", Vector3(1.4, 0.0, 0.4), -0.2, 1.05)
			stand(h, "cabinet", Vector3(-width / 2 + 1.1, 0.0, -depth / 2 + 0.75), 0.0, 0.95)
			stand(h, "chair", Vector3(2.2, 0.0, 0.5), 2.2, 1.0)
			stand(h, "vase", Vector3(-width / 2 + 1.9, 0.0, -depth / 2 + 0.6), 0.0, 1.0)
			stand(h, "crate", Vector3(width / 2 - 0.85, 0.0, -depth / 2 + 0.8), 0.1, 0.9)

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
	var mosque_y := noise.get_noise_2d(0.0, -36.0) * 0.6 + 0.2
	spots.append([Vector2(0.0, -36.0), Vector2(10.5, 9.5), mosque_y])
	spots.append([Vector2(15.2, -31.15), Vector2(4.4, 6.4), noise.get_noise_2d(15.2, -31.15) * 0.6 + 0.2])
	pads = spots
	ground()

	# --- ordinary houses with furnishings
	var h1 := house(Vector2(-10, 19), WEST, 5, 5, 3.0)
	dress(h1, "table", 5, 5)
	var h2 := house(Vector2(10, 14), -WEST, 5, 5, 2.8)
	dress(h2, "cabinet", 5, 5)
	var h3 := house(Vector2(11, 1), -WEST, 4.6, 5, 3.3)
	dress(h3, "chest", 4.6, 5)
	# Bi Bi Sakineh's house: at night, while she sleeps, the door does not open
	var sak := house(Vector2(-10, -3), WEST + 0.1, 6, 5, 3.1, true, 0.0, "", w.sakineh_door_gate)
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
	# the outer wall runs behind the mosque now (it used to cut straight through the hall)
	wall_line([Vector2(-27, -44.5), Vector2(-25, 0), Vector2(-27, 35), Vector2(27, 35), Vector2(25, 0), Vector2(27, -44.5), Vector2(-27, -44.5)])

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
		[[0.9, -17.0], [4.2, -17.4]],
		[[3.4, -23.8], [8.0, -24.1], [13.0, -24.2], [18.2, -24.2]]
	]
	for sl in side_lanes:
		var pts: Array = []
		for q in sl:
			pts.append(Vector2(q[0], q[1]))
		ribbon(pts, 0.78, 0.032, mat("cobble_path", Color(0.58, 0.52, 0.45), 0.42), false)
	# the side alley that runs east to the old bathhouse, wide enough to walk
	ribbon([Vector2(3.4, -23.8), Vector2(8.0, -24.1), Vector2(13.0, -24.2), Vector2(18.2, -24.2)], 1.15, 0.03, mat("cobble_path", Color(0.6, 0.54, 0.46), 0.42), false)
	# the last stretch down to the bathhouse door
	ribbon([Vector2(0.4, -22.0), Vector2(0.1, -25.0), Vector2(0.0, -27.2)], 1.25, 0.032, mat("cobble_path", Color(0.6, 0.54, 0.46), 0.42), false)

	# Lane lanterns (warm, flickering).
	for p in [Vector2(-4.6, 25), Vector2(5.2, 17), Vector2(-4.2, 12), Vector2(6.6, 3), Vector2(-3.8, -3),
			Vector2(9.5, -23.9), Vector2(-2.5, -16), Vector2(4.4, -24), Vector2(-1.0, 31)]:
		var y := height(p.x, p.y)
		w.Kit.block(w.world, Vector3(p.x, y + 1.55, p.y), Vector3(0.16, 0.5, 0.16), wood())
		var l: OmniLight3D = w.lamp(Vector3(p.x, y + 2.0, p.y), Color(1.0, 0.62, 0.32), 6.5)
		l.set_meta("base", 1.2)
		w.Kit.mesh(w.world, _glow_orb(), Vector3(p.x, y + 1.86, p.y), w.glow(Color(1.0, 0.62, 0.32)))
		Kit_prop(w.world, "lantern", Vector3(p.x, y + 1.82, p.y), 0.0, 0.75)

	# Scattered props in the alleys: pots, baskets, fallen crates.
	var alley_props := [
		["pot", Vector3(-6.0, 0, 20.5), 0.4, 1.0], ["barrel", Vector3(8.4, 0, 13.2), 0.0, 1.0],
		["crate", Vector3(-6.8, 0, 9.6), 0.7, 0.9], ["vase", Vector3(8.9, 0, 4.0), 0.2, 1.0],
		["pot", Vector3(-8.3, 0, -1.0), 1.0, 1.1], ["barrel", Vector3(-11.0, 0, -13.2), 0.0, 1.0],
		["crate", Vector3(8.6, 0, -19.0), 0.4, 1.0], ["shrub", Vector3(3.4, 0, 23.2), 0.0, 0.5],
		["shrub", Vector3(-3.4, 0, 17.0), 0.3, 0.55], ["dead_tree", Vector3(-18.6, 0, 15.5), 0.6, 1.0],
		["shrub", Vector3(-4.4, 0, -23.0), 0.2, 0.5], ["barrel", Vector3(4.0, 0, -27.2), 0.0, 0.9],
		["crate", Vector3(16.6, 0, -23.4), 0.5, 0.85], ["pot", Vector3(6.2, 0, -25.3), 0.3, 1.0]
	]
	for ap in alley_props:
		var apx: float = ap[1].x
		var apz: float = ap[1].z
		Kit_prop(w.world, ap[0], Vector3(apx, height(apx, apz) + LIFT.get(ap[0], 0.0) * ap[3], apz), ap[2], ap[3])

	# --- the grand mosque at the head of the lane (where the bathhouse once stood)
	build_mosque(mosque_y)
	# --- the old bathhouse, now tucked into the eastern side alley
	var by := height(15.2, -24.4)
	build_bathhouse_alley(by)
	var dark: StandardMaterial3D = w.glow(Color(0.01, 0.01, 0.02))
	for hh in [h2, sak, h1]:
		w.Kit.badgir(hh, Vector3(-1.4, 3.0, -1.4), mud(), dark)

	# Ramp to a rooftop.
	var top := h3.position.y + 3.4
	var low := height(11, 8.5)
	var ramp := solid(w.world, Vector3(11, (top + low) / 2 - 0.1, 7.0), Vector3(Vector2(7, top - low).length(), 0.2, 1.4), mud(), -atan2(top - low, 7.0))
	ramp.rotation.y = -WEST
	ramp.rotation.z = atan2(top - low, 7.0)

	build_rahman_house(sak)

	# Moonlight: dim, cold, with real shadows (main.gd drives colour/energy by the clock).
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.8, 0.6, 0)
	moon.light_color = Color(0.60, 0.55, 0.84)
	moon.light_energy = 0.34
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.directional_shadow_max_distance = 55.0
	w.world.add_child(moon)
	w.sun = moon

	w.dust(Vector3(14, 1.2, 20), 120)

	# Spawn point.
	w.player.position = Vector3(0, height(0, 29) + 1.0, 29)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0
	if w.spawn == "bath":
		w.player.position = Vector3(15.2, height(15.2, -23.2) + 1.0, -23.2)
		w.player.rotation = Vector3.ZERO

	# --- story objects in the village
	_build_village_story(sak, by)

	w.shot_spots[1] = [
		[Vector3(0, 1.25, 29), Vector3(0, 2.2, 0)],
		[Vector3(-0.6, 1.5, 14), Vector3(0.6, 2.2, 2)],
		[Vector3(1.5, 1.55, -19.0), Vector3(0.0, 4.2, -30.2)],
		[Vector3(0, 1.5, -30.8), Vector3(0, 2.2, -43.0)],
		[Vector3(5.2, 1.5, -38.5), Vector3(1.0, 1.2, -35.0)],
		[Vector3(10.4, 1.55, -23.0), Vector3(15.2, 1.6, -25.9)],
		[main_hall.to_global(Vector3(0, 1.4, 1.6)), main_hall.to_global(Vector3(-1.5, 0.9, -1.6))],
		[upper.to_global(Vector3(0.5, 1.4, 1.0)), upper.to_global(Vector3(2.4, 0.5, -0.8))],
		[sak.to_global(Vector3(0, 1.45, 1.9)), sak.to_global(Vector3(0.4, 1.1, -1.2))],
		[Vector3(-4, 9.0, 20.0), Vector3(5, 1.0, -14.0)],
		[Vector3(1.2, 1.6, -18.2), Vector3(0.0, 10.2, -37.0)],
		[Vector3(0.0, 1.6, -39.0), Vector3(0.0, 2.35, -43.7)],
		[Vector3(13.4, 1.5, -22.4), Vector3(15.2, 1.45, -25.9)],
		[main_hall.to_global(Vector3(-1.1, 1.35, 0.0)), main_hall.to_global(Vector3(-2.45, 0.88, -1.6))],
		[well.to_global(Vector3(0.3, 1.6, 1.9)), well.to_global(Vector3(0.0, 0.55, -0.8))],
		[Vector3(11.0, main_hall.position.y + 1.55, -11.0), Vector3(12.5, main_hall.position.y + 0.25, -13.5)]
	]
	# extra daytime shots (--shots-day): the mosque with Bi Bi Sakineh, then her house
	w.shot_spots_day[1] = [
		[Vector3(1.5, 1.55, -19.0), Vector3(0.0, 4.2, -30.2)],
		[Vector3(0.0, 1.6, -30.8), Vector3(0.0, 1.8, -40.0)],
		[Vector3(2.3, 1.5, -32.5), Vector3(2.3, 1.15, -35.0)],
		[Vector3(0.0, 1.6, -36.5), Vector3(0.0, 1.7, -44.0)],
		[Vector3(0.0, 1.6, -39.2), Vector3(0.0, 2.3, -43.7)],
		[Vector3(1.2, 1.6, -17.0), Vector3(0.0, 10.5, -37.0)],
		[Vector3(-9.0, 2.0, 6.0), Vector3(0.0, 9.5, -37.0)]
	]
	w.shot_spots_home[1] = [
		[sak.to_global(Vector3(0, 1.4, 1.8)), sak.to_global(Vector3(0.35, 0.62, -1.25))],
		[sak.to_global(Vector3(1.7, 1.25, 1.0)), sak.to_global(Vector3(0.35, 0.55, -1.25))]
	]
	w.shot_spots_sleep[1] = [
		[sak.to_global(Vector3(0.5, 1.3, 1.4)), sak.to_global(Vector3(1.5, 0.22, -1.75))]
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
	w.use("basin", howz + Vector3(0, 0.2, 0), Vector3(2.9, 0.05, 2.9), Color.BLACK, "نگاه کردن به حوض", func():
		if w.flags.get("howz_dry", false):
			w.read("حوض خشک است؛ کفِ ترک‌خورده‌اش بوی سال‌ها تشنگی می‌دهد.")
			return
		w.listen("basin", "در آب حوض، پنجره‌ی طبقه‌ی بالا روشن است؛ اما آن بالا تاریک است.\n\nناگهان آب حوض کشیده می‌شود و می‌رود؛ کفِ خشکَش ترک می‌خورد.")
		w.drain_howz())
	w.items["basin"].get_child(0).material_override = w.Kit.water()
	w.howz_water = w.items["basin"].get_child(0)
	# the cracked mud bed that shows once the water has drained away
	var dry_bed: MeshInstance3D = w.Kit.block(w.world, howz + Vector3(0, 0.035, 0), Vector3(2.86, 0.05, 2.86), w.Kit.cracked_mud())
	dry_bed.visible = false
	w.howz_bed = dry_bed

	# courtyard props (clear of the walls, the howz and the well shed)
	stand(w.world, "dead_tree", Vector3(14.8, base, -10.5), 0.6, 1.1)
	stand(w.world, "pot", Vector3(13.6, base, -19.4), 0.0, 1.1)
	stand(w.world, "vase", Vector3(15.2, base, -20.6), 0.2, 1.0)
	stand(w.world, "table", Vector3(16.1, base, -16.7), 0.4, 1.0)
	stand(w.world, "chair", Vector3(15.0, base, -16.4), 2.6, 1.0)

	# main hall interior dressing
	stand(main_hall, "table", Vector3(-2.6, 0.0, -1.6), 0.2, 1.05)
	stand(main_hall, "chair", Vector3(-2.6, 0.0, -0.45), 0.0, 1.0)
	stand(main_hall, "cabinet", Vector3(3.0, 0.0, -1.55), PI, 0.95)
	stand(main_hall, "crate", Vector3(1.5, 0.0, -2.3), 0.1, 0.9)
	stand(main_hall, "vase", Vector3(-4.0, 0.0, -2.4), 0.0, 1.0)
	w.Kit.prop(main_hall, "lantern", Vector3(-4.0, 2.1, 2.2), 0.0, 0.85)

	# upper room: the bed with a woven blanket and a pillow, the photo, a cabinet
	stand(upper, "cabinet", Vector3(3.4, 0.0, 1.2), PI, 0.85)
	var bed_wood: StandardMaterial3D = mat("aged_wood", Color(0.4, 0.29, 0.19), 0.5)
	var blanket: StandardMaterial3D = w.Kit.pbr("fabric", Color(0.86, 0.8, 0.76), 1.6, 1.5)
	w.Kit.block(upper, Vector3(2.8, 0.1, -0.5), Vector3(1.26, 0.2, 2.26), bed_wood)
	w.Kit.block(upper, Vector3(2.8, 0.28, -0.5), Vector3(1.12, 0.2, 2.12), blanket)
	w.Kit.block(upper, Vector3(2.8, 0.39, 0.24), Vector3(1.17, 0.05, 0.6), w.Kit.flat(Color(0.34, 0.1, 0.08)))
	w.Kit.block(upper, Vector3(2.8, 0.42, -1.42), Vector3(0.68, 0.12, 0.32), blanket)
	w.Kit.block(upper, Vector3(2.8, 0.26, 1.18), Vector3(1.3, 0.32, 0.14), bed_wood)

	# guest room: rug + table
	stand(guest, "table", Vector3(0.9, 0.0, -0.9), 0.2, 1.0)
	stand(guest, "chair", Vector3(-0.6, 0.0, -0.8), 0.4, 1.0)
	stand(guest, "pot", Vector3(1.7, 0.0, -1.3), 0.0, 0.9)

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
	w.pickup_item("key", main_hall.to_global(Vector3(-2.2, 0.86, -1.5)), Vector3(0.3, 0.12, 0.2), "برداشتن کلید زنگ‌زده",
		"کلیدی زنگ‌زده به شکل عصا. روی آن با میخ خراشیده شده:\n«حمام — اتاق سرویس»")
	# checkpoint: sleeping on the upper floor
	w.use("bed", upper.to_global(Vector3(2.8, 0.52, -0.7)), Vector3(0.9, 0.2, 0.45), Color(0.8, 0.75, 0.65), "خوابیدن تا صبح و ذخیره‌ی بازی", func():
		w.sleep_until_morning())
	w.items["bed"].get_child(0).hide()
	# the mouth of the qanat: a stone curb around the shaft, a windlass with a
	# rope and a bucket, and a hinged plank hatch over the opening
	var wx := 0.0
	var wz := -0.8
	for sx in [-1.0, 1.0]:
		w.Kit.block(well, Vector3(wx + sx * 0.72, 0.24, wz), Vector3(0.28, 0.48, 1.72), stone())
		w.Kit.block(well, Vector3(wx, 0.24, wz + sx * 0.72), Vector3(1.72, 0.48, 0.28), stone())
	w.Kit.block(well, Vector3(wx, 0.035, wz), Vector3(1.2, 0.07, 1.2), w.Kit.flat(Color(0.004, 0.006, 0.008)))
	for sx in [-1.0, 1.0]:
		w.Kit.block(well, Vector3(wx + sx * 0.98, 0.95, wz - 0.6), Vector3(0.14, 1.3, 0.14), wood(Color(0.45, 0.34, 0.24)))
	var beam: MeshInstance3D = w.Kit.cylinder(well, Vector3(wx, 1.62, wz - 0.6), 0.07, 0.07, 2.12, wood(Color(0.5, 0.38, 0.26)), 12)
	beam.rotation.z = PI * 0.5
	w.Kit.cylinder(well, Vector3(wx, 1.28, wz - 0.44), 0.02, 0.02, 0.78, w.Kit.flat(Color(0.42, 0.36, 0.26)), 8)
	w.Kit.cylinder(well, Vector3(wx, 0.8, wz - 0.44), 0.16, 0.13, 0.26, wood(Color(0.38, 0.28, 0.2)), 12)
	var hatch_pivot := Node3D.new()
	hatch_pivot.position = well.to_global(Vector3(wx, 0.53, wz - 0.78))
	w.world.add_child(hatch_pivot)
	var hatch_leaf := Node3D.new()
	hatch_leaf.position = Vector3(0.0, 0.0, 0.6)
	hatch_pivot.add_child(hatch_leaf)
	var hatch_wood := wood(Color(0.36, 0.27, 0.18))
	w.Kit.block(hatch_leaf, Vector3.ZERO, Vector3(1.5, 0.09, 1.18), hatch_wood)
	for k in 4:
		w.Kit.block(hatch_leaf, Vector3(-0.54 + k * 0.36, 0.058, 0.0), Vector3(0.06, 0.03, 1.12), w.Kit.flat(Color(0.14, 0.11, 0.08)))
	for sx in [-1.0, 1.0]:
		w.Kit.block(hatch_leaf, Vector3(0.0, 0.062, sx * 0.42), Vector3(1.46, 0.035, 0.1), w.Kit.flat(Color(0.2, 0.15, 0.1)))
	w.Kit.cylinder(hatch_leaf, Vector3(0.0, 0.1, 0.48), 0.07, 0.07, 0.03, w.Kit.flat(Color(0.12, 0.11, 0.1)), 12)
	w.qanat_hatch = hatch_pivot
	w.use("qanat", well.to_global(Vector3(0, 0.66, -0.8)), Vector3(1.3, 0.32, 1.3), Color(0.01, 0.01, 0.015), "پایین رفتن به قنات", func():
		if "book2" in w.found:
			w.open_qanat_hatch()
		else:
			w.read("پیش از پایین رفتن، باید رازِ حمام را بفهمی."))
	w.items["qanat"].get_child(0).hide()

func _build_village_story(sak: Node3D, by: float) -> void:
	# --- Bi Bi Sakineh: by day she sits in the mosque, at night she sleeps at home.
	sek_mosque = Props.sekine(w.world)
	sek_mosque.position = Vector3(2.3, mosque_y, -35.0)
	sek_mosque.rotation.y = 0.0
	w.sek_mosque = sek_mosque
	# at home she sits on the floor in her chador, facing the door; asleep she
	# lies curled on her side against the back wall
	sek_home = Props.sekine(w.world, true)
	home_pos = sak.to_global(Vector3(0.35, 0.02, -1.25))
	home_yaw = sak.rotation.y + 0.22
	sek_home.position = home_pos
	sek_home.rotation.y = home_yaw
	w.sek_home = sek_home
	w.sek_home_sleep = Props.sekine(w.world, true)
	w.sek_home_sleep.position = sak.to_global(Vector3(2.05, 0.02 + 0.36, -1.75))
	w.sek_home_sleep.rotation = Vector3(0.0, home_yaw, 1.45)
	w.sek_home_sleep.visible = false
	w.home_pos = home_pos
	w.home_yaw = home_yaw
	w.use("sekine_mosque", Vector3(2.3, mosque_y + 1.05, -35.0), Vector3(0.9, 1.85, 0.8), Color(0.08, 0.07, 0.1), "حرف زدن با بی‌بی سکینه", w.talk_mosque)
	w.items["sekine_mosque"].get_child(0).hide()
	w.use("sekine_home", sak.to_global(Vector3(0.35, 0.62, -1.25)), Vector3(0.95, 1.25, 0.95), Color(0.08, 0.07, 0.1), "حرف زدن با بی‌بی سکینه", w.talk_home)
	w.items["sekine_home"].get_child(0).hide()
	# the bathhouse door, down the eastern side alley
	w.use("bath_door", Vector3(15.2, by + 1.15, -25.72), Vector3(1.3, 2.3, 0.18), Color(0.28, 0.15, 0.07), "ورود به حمام", func():
		if "key" not in w.found:
			w.read("در حمام با قفل زنگ‌زده بسته شده است. کلید اتاق سرویس کجاست؟")
			sfx("doors/door_locked.ogg", Vector3(15.2, by + 1.2, -25.6))
		elif "sekine" not in w.found:
			w.read("پیش از وارد شدن، باید بدانی در حمام چه گذشته است. اول به خانهٔ بی‌بی سکینه برو.")
		else:
			w.open_bath_door())
	w.items["bath_door"].get_child(0).hide()
	w.refresh_sakineh()

# ---------------------------------------------------------------- mosque

var mosque_y := 0.0
var mosque_at := Vector3.ZERO
var sek_mosque: Node3D
var sek_home: Node3D
var home_pos := Vector3.ZERO
var home_yaw := 0.0

# The grand mosque of Saraban: a tall tiled portal with two minarets, a domed
# shabestan with a forest of columns, a mihrab and a minbar — lit warm and
# always open, the one place in the village that never goes dark.
func build_mosque(base_y: float) -> void:
	mosque_y = base_y
	mosque_at = Vector3(0.0, base_y + 12.0, -30.4)
	w.mosque_at = mosque_at
	var m := Node3D.new()
	m.name = "Mosque"
	m.position = Vector3(0, base_y, 0)
	w.world.add_child(m)
	var brick_m := brick(Color(0.92, 0.76, 0.58))
	var brick_dark := brick(Color(0.72, 0.58, 0.44))
	var tile_m := mat("bath_tile", Color(0.22, 0.36, 0.46), 0.6)
	var plaster_m := mat("plaster", Color(0.86, 0.78, 0.64), 0.35)
	var carpet: StandardMaterial3D = w.Kit.rug()
	var warm := Color(1.0, 0.64, 0.34)

	# --- plinth (flush with the lane, no step to trip on)
	solid(m, Vector3(0, -0.16, -36.0), Vector3(19.6, 0.32, 18.4), mat("old_brick", Color(0.62, 0.5, 0.42)))

	# --- portal (pishtaq): 10 m tall wall with a deep pointed arch
	for sx in [-1.0, 1.0]:
		solid(m, Vector3(sx * 5.6, 5.0, -30.2), Vector3(6.8, 10.0, 0.8), brick_m)
	solid(m, Vector3(0, 7.05, -30.2), Vector3(4.4, 5.9, 0.8), brick_m)
	var arch_frame := Node3D.new()
	arch_frame.position = Vector3(0, 0, -29.75)
	m.add_child(arch_frame)
	w.Kit.arch(arch_frame, 0.0, 5.0, 3.9, 1.7, tile_m, 0.7)
	for sx in [-1.0, 1.0]:
		w.Kit.block(m, Vector3(sx * 2.75, 5.2, -29.72), Vector3(0.55, 10.4, 0.2), tile_m)
	w.Kit.block(m, Vector3(0, 9.9, -29.72), Vector3(6.1, 0.6, 0.2), tile_m)
	# glowing calligraphy band across the portal
	w.Kit.block(m, Vector3(0, 8.3, -29.7), Vector3(4.2, 0.75, 0.12), w.glow(Color(0.95, 0.72, 0.32)))
	for i in 9:
		w.Kit.block(m, Vector3(-1.8 + i * 0.45, 8.3, -29.62), Vector3(0.09, 0.62, 0.08), w.Kit.flat(Color(0.06, 0.04, 0.02)))
	# two flanking lanterns on the portal
	for sx in [-1.0, 1.0]:
		w.Kit.prop(m, "lantern", Vector3(sx * 2.95, 3.1, -29.55), 0.0, 0.85)
		w.Kit.mesh(m, _glow_orb(), Vector3(sx * 2.95, 3.16, -29.5), w.glow(warm))
		var pl: OmniLight3D = w.lamp(m.to_global(Vector3(sx * 2.95, 3.2, -29.4)), warm, 7.5)
		pl.set_meta("base", 1.15)

	# --- two minarets
	for sx in [-1.0, 1.0]:
		var mx: float = sx * 5.3
		w.Kit.cylinder(m, Vector3(mx, 6.2, -30.6), 0.62, 0.86, 12.4, brick_m, 14)
		w.Kit.cylinder(m, Vector3(mx, 9.4, -30.6), 0.98, 0.98, 0.3, brick_dark, 14)
		w.Kit.cylinder(m, Vector3(mx, 9.75, -30.6), 0.66, 0.66, 0.5, tile_m, 14)
		w.Kit.cylinder(m, Vector3(mx, 12.9, -30.6), 0.2, 0.66, 1.3, tile_m, 12)
		w.Kit.ball(m, Vector3(mx, 13.7, -30.6), 0.2, w.glow(warm))
		var ml: OmniLight3D = w.lamp(m.to_global(Vector3(mx, 10.3, -30.0)), warm, 9.0)
		ml.set_meta("base", 0.9)

	# --- shabestan shell: side walls, qibla wall, ceiling strips around the dome
	for sx in [-1.0, 1.0]:
		solid(m, Vector3(sx * 8.6, 3.1, -37.0), Vector3(0.8, 6.2, 14.4), brick_m)
	solid(m, Vector3(0, 3.1, -44.0), Vector3(18.0, 6.2, 0.8), brick_m)
	solid(m, Vector3(0, 6.25, -31.6), Vector3(18.0, 0.5, 2.9), brick_dark)
	solid(m, Vector3(0, 6.25, -42.6), Vector3(18.0, 0.5, 2.9), brick_dark)
	for sx in [-1.0, 1.0]:
		solid(m, Vector3(sx * 6.55, 6.25, -37.0), Vector3(4.9, 0.5, 8.0), brick_dark)
	# the dome, seen from inside
	var dome_m: StandardMaterial3D = w.Kit.pbr("plaster", Color(0.55, 0.62, 0.6), 0.3)
	dome_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := SphereMesh.new()
	dome.radius = 4.3
	dome.height = 4.3
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 16
	w.Kit.mesh(m, dome, Vector3(0, 6.2, -37.0), dome_m)
	for i in 8:
		var a := i * TAU / 8.0
		w.Kit.mesh(m, _glow_orb(), Vector3(cos(a) * 3.0, 7.4, -37.0 + sin(a) * 3.0), w.glow(Color(0.9, 0.7, 0.4)))
	var oculus: OmniLight3D = w.lamp(m.to_global(Vector3(0, 9.6, -37.0)), warm, 11.0)
	oculus.set_meta("base", 1.25)
	_golden_dome(m)

	# --- columns and arcades
	for sx in [-1.0, 1.0]:
		for cz in [-33.6, -36.4, -39.2, -42.0]:
			var cx: float = sx * 3.7
			w.Kit.cylinder(m, Vector3(cx, 0.25, cz), 0.36, 0.4, 0.3, brick_dark, 12)
			w.Kit.cylinder(m, Vector3(cx, 2.9, cz), 0.3, 0.33, 5.1, plaster_m, 14)
			w.Kit.block(m, Vector3(cx, 5.55, cz), Vector3(0.85, 0.3, 0.85), brick_dark)
			w.Kit.block(m, Vector3(cx, 5.9, cz), Vector3(1.6, 0.45, 1.6), brick_dark)
		w.Kit.block(m, Vector3(sx * 3.7, 5.95, -37.8), Vector3(0.42, 0.45, 9.2), brick_dark)
	for cz in [-33.6, -36.4, -39.2, -42.0]:
		w.Kit.block(m, Vector3(0, 5.95, cz), Vector3(7.6, 0.36, 0.4), brick_dark)
	for cz in [-35.0, -37.8, -40.6]:
		w.Kit.arch(m, cz, 7.4, 5.2, 0.7, brick_dark, 0.3)

	# --- the carpet (one large rug under the whole prayer hall)
	w.Kit.block(m, Vector3(0, 0.03, -37.0), Vector3(15.8, 0.03, 12.6), carpet)

	# --- the mihrab on the qibla wall (tiled niche, muqarnas hood, lamp) + minbar
	_mihrab(m)
	for i in 4:
		w.Kit.block(m, Vector3(3.1, 0.25 + i * 0.26, -42.6 - i * 0.35), Vector3(1.1, 0.26 + i * 0.52, 0.5), mat("aged_wood", Color(0.55, 0.4, 0.28)))
	# a Quran stand (rehal) beside the mihrab
	for sx in [-1.0, 1.0]:
		var leg: MeshInstance3D = w.Kit.block(m, Vector3(-2.6 + sx * 0.14, 0.55, -42.4), Vector3(0.06, 0.7, 0.5), mat("aged_wood", Color(0.5, 0.36, 0.24)))
		leg.rotation.z = sx * 0.35
	w.Kit.block(m, Vector3(-2.6, 0.95, -42.4), Vector3(0.55, 0.05, 0.42), w.Kit.flat(Color(0.85, 0.8, 0.66)))

	# --- hanging lamps: warm pools of light the length of the hall
	for p in [Vector3(0, 4.5, -33.2), Vector3(0, 4.6, -36.6), Vector3(0, 4.5, -40.2),
			Vector3(-6.2, 3.6, -34.5), Vector3(6.2, 3.6, -34.5), Vector3(-6.2, 3.6, -40.5), Vector3(6.2, 3.6, -40.5)]:
		w.Kit.block(m, Vector3(p.x, p.y + 0.55, p.z), Vector3(0.05, 1.1, 0.05), w.Kit.flat(Color(0.1, 0.08, 0.05)))
		w.Kit.mesh(m, _glow_orb(), p, w.glow(warm))
		w.Kit.prop(m, "lantern", Vector3(p.x, p.y - 0.05, p.z), 0.0, 0.95)
		var hl: OmniLight3D = w.lamp(m.to_global(p), warm, 9.5)
		hl.set_meta("base", 1.35)
	for i in 6:
		var a2 := i * TAU / 6.0
		w.Kit.mesh(m, _glow_orb(), Vector3(cos(a2) * 0.9, 5.3, -37.0 + sin(a2) * 0.9), w.glow(Color(1.0, 0.8, 0.5)))

	# --- a few pieces of furniture: bookshelf cabinets, water jar, extra lanterns
	w.Kit.prop(m, "cabinet", Vector3(-7.6, 0.0, -41.6), PI * 0.5, 0.95)
	w.Kit.prop(m, "cabinet", Vector3(-7.6, 0.0, -32.6), PI * 0.5, 0.9)
	w.Kit.prop(m, "pot", Vector3(7.4, 0.0, -42.6), 0.3, 1.1)
	w.Kit.prop(m, "vase", Vector3(7.4, 0.0, -41.0), 0.0, 1.0)
	w.Kit.prop(m, "crate", Vector3(-7.2, 0.0, -38.6), 0.2, 0.85)
	w.dust(Vector3(6.5, 1.4, 5.5), 70, Color(0.9, 0.76, 0.55))

# The mihrab: a deep tiled niche in the qibla wall, framed by engaged columns
# and a tiled pishtaq band, with a gold-trimmed muqarnas hood, a glowing
# calligraphy band, a mosaic dado and a lantern hanging in front of it.
func _mihrab(m: Node3D) -> void:
	var tile: ShaderMaterial = w.Kit.tilework(1.45, 0.07)
	var fine: ShaderMaterial = w.Kit.tilework(2.6, 0.1)
	var gold: StandardMaterial3D = w.Kit.gold(0.55)
	var mosaic: StandardMaterial3D = w.Kit.pbr("mosaic", Color(0.95, 0.9, 0.84), 1.1, 1.6)
	var z := -43.62
	# the dark tiled niche, its tiled inner panel and the gold slab at its heart
	var inner_tile: ShaderMaterial = w.Kit.tilework(2.3, 0.22)
	w.Kit.block(m, Vector3(0.0, 1.95, z + 0.09), Vector3(2.5, 3.9, 0.06), w.glow(Color(0.02, 0.06, 0.09)))
	w.Kit.block(m, Vector3(0.0, 1.95, z + 0.13), Vector3(1.75, 3.1, 0.06), inner_tile)
	w.Kit.block(m, Vector3(0.0, 1.95, z + 0.17), Vector3(0.28, 2.05, 0.05), w.glow(Color(0.95, 0.74, 0.36)))
	# the outer tiled frame with columns and gold capitals
	for sx in [-1.0, 1.0]:
		w.Kit.block(m, Vector3(sx * 1.66, 2.15, z), Vector3(0.5, 4.3, 0.26), tile)
		w.Kit.cylinder(m, Vector3(sx * 1.66, 0.62, z + 0.1), 0.2, 0.25, 1.24, mosaic, 16)
		w.Kit.block(m, Vector3(sx * 1.66, 1.28, z + 0.08), Vector3(0.46, 0.18, 0.4), gold)
		w.Kit.block(m, Vector3(sx * 1.66, 4.3, z + 0.08), Vector3(0.64, 0.26, 0.42), gold)
		w.Kit.block(m, Vector3(sx * 2.0, 2.15, z - 0.02), Vector3(0.18, 4.3, 0.2), gold)
	w.Kit.block(m, Vector3(0.0, 4.55, z), Vector3(4.2, 0.6, 0.3), tile)
	w.Kit.block(m, Vector3(0.0, 4.28, z + 0.06), Vector3(4.2, 0.14, 0.36), gold)
	# the pointed arch of the niche
	var arch_frame := Node3D.new()
	arch_frame.position = Vector3(0.0, 0.0, z + 0.06)
	m.add_child(arch_frame)
	w.Kit.arch(arch_frame, 0.0, 2.55, 2.65, 1.3, tile, 0.46)
	w.Kit.arch(arch_frame, 0.03, 1.85, 2.5, 0.95, gold, 0.28)
	# muqarnas hood: tiers of small gold-trimmed cells stepping up inside the arch
	for r in 5:
		var n: int = 5 - r
		for k in n:
			var cx: float = (k - (n - 1) * 0.5) * (0.58 - r * 0.05)
			var cy: float = 3.02 + r * 0.25
			var cell: MeshInstance3D = w.Kit.block(m, Vector3(cx, cy, z + 0.05 + r * 0.03), Vector3(0.4 - r * 0.04, 0.22, 0.2), fine)
			cell.rotation.z = PI * 0.25
			w.Kit.block(m, Vector3(cx, cy - 0.11, z + 0.1 + r * 0.03), Vector3(0.3 - r * 0.03, 0.05, 0.12), gold)
	# a glowing calligraphy band above the arch
	w.Kit.block(m, Vector3(0.0, 4.05, z + 0.2), Vector3(2.7, 0.32, 0.08), w.glow(Color(0.95, 0.74, 0.36)))
	for i in 10:
		w.Kit.block(m, Vector3(-1.15 + i * 0.256, 4.05, z + 0.245), Vector3(0.065, 0.24, 0.05), w.Kit.flat(Color(0.05, 0.035, 0.02)))
	# mosaic dado along the foot of the frame
	w.Kit.block(m, Vector3(0.0, 0.34, z + 0.1), Vector3(3.9, 0.68, 0.22), mosaic)
	# the lantern hanging in front of the mihrab
	w.Kit.block(m, Vector3(0.0, 4.55, z + 1.05), Vector3(0.04, 2.9, 0.04), w.Kit.flat(Color(0.1, 0.08, 0.05)))
	w.Kit.prop(m, "lantern", Vector3(0.0, 3.05, z + 1.05), 0.0, 0.95)
	w.Kit.mesh(m, _glow_orb(), Vector3(0.0, 3.18, z + 1.05), w.glow(Color(1.0, 0.78, 0.45)))
	var ml: OmniLight3D = w.lamp(m.to_global(Vector3(0.0, 3.0, z + 1.2)), Color(1.0, 0.8, 0.5), 7.0)
	ml.set_meta("base", 1.25)

# The golden dome: a bulbous onion dome with gold ribs on a tiled drum with a
# ring of small lit windows, crowned by a finial with a crescent.
func _golden_dome(m: Node3D) -> void:
	var gold: StandardMaterial3D = w.Kit.gold(0.75)
	var dome_gold: StandardMaterial3D = w.Kit.gold(1.45)
	var tile: ShaderMaterial = w.Kit.tilework(1.25, 0.07)
	var brick_m: StandardMaterial3D = brick(Color(0.86, 0.7, 0.54))
	var cx := 0.0
	var cz := -37.0
	# a square brick base seats the drum on the roof of the prayer hall
	w.Kit.block(m, Vector3(cx, 6.85, cz), Vector3(11.6, 0.8, 11.6), brick_m)
	w.Kit.block(m, Vector3(cx, 7.32, cz), Vector3(11.1, 0.2, 11.1), gold)
	# the drum: a tall tiled cylinder ringed with small lit windows and gold pilasters
	var drum_bottom := 7.4
	var drum_top := 13.0
	var drum_h: float = drum_top - drum_bottom
	w.Kit.cylinder(m, Vector3(cx, (drum_bottom + drum_top) * 0.5, cz), 4.85, 5.0, drum_h, tile, 40)
	w.Kit.cylinder(m, Vector3(cx, drum_bottom + 0.12, cz), 5.12, 5.12, 0.24, gold, 40)
	w.Kit.cylinder(m, Vector3(cx, drum_top - 0.1, cz), 5.12, 5.02, 0.22, gold, 40)
	for i in 16:
		var a := i * TAU / 16.0
		var wx: float = cos(a) * 4.94
		var wz: float = cz + sin(a) * 4.94
		var win: MeshInstance3D = w.Kit.block(m, Vector3(cx + wx, drum_bottom + 2.9, wz), Vector3(0.62, 1.9, 0.4), w.glow(Color(0.95, 0.7, 0.34)))
		win.rotation.y = -a
		var pa := a + TAU / 32.0
		var pil: MeshInstance3D = w.Kit.block(m, Vector3(cx + cos(pa) * 4.98, drum_bottom + drum_h * 0.5, cz + sin(pa) * 4.98), Vector3(0.16, drum_h - 0.4, 0.14), gold)
		pil.rotation.y = -pa
	# the bulbous onion dome
	var profile := [
		Vector2(5.1, 0.0), Vector2(5.36, 0.6), Vector2(5.44, 1.5), Vector2(5.28, 2.7),
		Vector2(4.86, 4.0), Vector2(4.1, 5.35), Vector2(3.1, 6.6), Vector2(1.95, 7.62),
		Vector2(0.98, 8.28), Vector2(0.42, 8.64), Vector2(0.0, 8.78)
	]
	var dome_y := drum_top
	var dome_mesh: ArrayMesh = w.Kit.revolve(profile, 48)
	w.Kit.mesh(m, dome_mesh, Vector3(cx, dome_y, cz), dome_gold)
	# gold ribs running up the dome
	for i in 16:
		var a := i * TAU / 16.0
		for k in profile.size() - 1:
			var p0: Vector2 = profile[k]
			var p1: Vector2 = profile[k + 1]
			if p0.x < 0.4:
				continue
			var r0: float = p0.x + 0.05
			var r1: float = p1.x + 0.05
			var q0 := Vector3(cx + cos(a) * r0, dome_y + p0.y, cz + sin(a) * r0)
			var q1 := Vector3(cx + cos(a) * r1, dome_y + p1.y, cz + sin(a) * r1)
			var mid: Vector3 = (q0 + q1) * 0.5
			var dir: Vector3 = (q1 - q0).normalized()
			var rib: MeshInstance3D = w.Kit.block(m, mid, Vector3(0.11, q0.distance_to(q1) + 0.08, 0.11), dome_gold)
			rib.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), mid)
	# finial: ball, spike and crescent
	var top_y: float = dome_y + 8.78
	w.Kit.ball(m, Vector3(cx, top_y + 0.3, cz), 0.42, gold)
	w.Kit.cylinder(m, Vector3(cx, top_y + 1.05, cz), 0.05, 0.14, 1.3, gold, 10)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.26
	tor.outer_radius = 0.46
	tor.rings = 22
	tor.ring_segments = 10
	var cres: MeshInstance3D = w.Kit.mesh(m, tor, Vector3(cx, top_y + 1.95, cz), gold)
	cres.rotation.x = PI * 0.5
	# warm lamps around the drum so the gold glints against the night sky
	for k in 4:
		var la := k * TAU / 4.0 + PI * 0.25
		var dl: OmniLight3D = w.lamp(m.to_global(Vector3(cx + cos(la) * 7.4, drum_top + 1.4, cz + sin(la) * 7.4)), Color(1.0, 0.8, 0.5), 15.0)
		dl.set_meta("base", 1.0)

# ---------------------------------------------------------------- bathhouse in the alley

func build_bathhouse_alley(base_y: float) -> void:
	var m := Node3D.new()
	m.name = "Bathhouse"
	m.position = Vector3(0, base_y, 0)
	w.world.add_child(m)
	var brick_m := brick(Color(0.85, 0.7, 0.55))
	# the block itself: x 12.0..18.4, z -36.4..-25.9, door on the north face
	solid(m, Vector3(15.2, 1.7, -31.15), Vector3(6.4, 4.0, 10.5), brick_m)
	for z in [-33.95, -31.15, -28.35]:
		var dome := SphereMesh.new()
		dome.radius = 1.55 if z == -31.15 else 1.2
		dome.height = dome.radius
		dome.is_hemisphere = true
		w.Kit.mesh(m, dome, Vector3(15.2, 3.7, z), mud(0.9))
	# the doorway: a dark recess behind a pair of studded wooden leaves, in a
	# tiled pointed arch between stone jambs under a wooden lintel
	w.Kit.block(m, Vector3(15.2, 1.25, -25.94), Vector3(1.5, 2.5, 0.1), w.Kit.flat(Color(0.018, 0.014, 0.012)))
	var face := Node3D.new()
	face.position = Vector3(15.2, 0.0, -25.86)
	m.add_child(face)
	var door_tile: ShaderMaterial = w.Kit.tilework(1.7, 0.06)
	w.Kit.arch(face, 0.0, 2.36, 2.32, 0.74, door_tile, 0.62)
	for sx in [-1.0, 1.0]:
		w.Kit.block(m, Vector3(15.2 + sx * 1.16, 1.3, -25.8), Vector3(0.34, 2.6, 0.34), stone())
		w.Kit.block(m, Vector3(15.2 + sx * 1.16, 0.2, -25.76), Vector3(0.42, 0.4, 0.42), stone())
	w.Kit.block(m, Vector3(15.2, 2.76, -25.78), Vector3(2.9, 0.24, 0.36), wood(Color(0.5, 0.38, 0.26)))
	var leaves := []
	var door_wood := wood(Color(0.4, 0.29, 0.19))
	var iron: StandardMaterial3D = w.Kit.flat(Color(0.11, 0.1, 0.09))
	for sx in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(15.2 + sx * 0.62, 0.0, -25.9)
		m.add_child(pivot)
		var leaf := Node3D.new()
		leaf.position = Vector3(-sx * 0.31, 1.12, 0.0)
		pivot.add_child(leaf)
		w.Kit.block(leaf, Vector3.ZERO, Vector3(0.62, 2.24, 0.09), door_wood)
		for by in [-0.86, -0.29, 0.29, 0.86]:
			w.Kit.block(leaf, Vector3(0.0, by, 0.055), Vector3(0.62, 0.09, 0.03), iron)
		for bx in [-0.21, 0.21]:
			w.Kit.block(leaf, Vector3(bx, 0.0, 0.05), Vector3(0.06, 2.2, 0.025), iron)
		for sy in [-0.58, 0.0, 0.58]:
			for bx in [-0.13, 0.13]:
				w.Kit.ball(leaf, Vector3(bx, sy, 0.07), 0.03, iron)
		w.Kit.ball(leaf, Vector3(-sx * 0.2, 0.0, 0.085), 0.07, iron)
		leaves.append(pivot)
	w.bath_leaves = leaves
	# a cold, sickly lamp over the door
	w.Kit.prop(m, "lantern", Vector3(15.2, 2.85, -25.62), 0.0, 0.8)
	w.Kit.mesh(m, _glow_orb(), Vector3(15.2, 2.9, -25.56), w.glow(Color(0.55, 0.7, 1.0)))
	var l: OmniLight3D = w.lamp(m.to_global(Vector3(15.2, 2.9, -25.3)), Color(0.55, 0.7, 1.0), 6.5)
	l.set_meta("base", 0.9)
	# a worn step and a heap of broken crates
	w.Kit.block(m, Vector3(15.2, 0.06, -25.55), Vector3(1.8, 0.12, 0.6), stone())
	w.Kit.prop(m, "crate", Vector3(13.0, 0.17 * 0.8, -25.1), 0.5, 0.8)
	w.Kit.prop(m, "barrel", Vector3(17.4, 0.0, -25.15), 0.2, 0.85)
