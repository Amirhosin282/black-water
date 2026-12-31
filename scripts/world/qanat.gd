extends RefCounted
# Chapter 4 — the endless qanat: a long, too-quiet underground water tunnel
# that should be shorter than it is. The tunnel is one continuous swept mesh
# along a polyline, so the bends are seamless masonry with no gaps to the void.

const Props := preload("res://scripts/world/props.gd")
const POINTS := [Vector2(0, 8), Vector2(0, -4), Vector2(4.5, -16), Vector2(-3.0, -28), Vector2(2.5, -42), Vector2(0, -56)]
const HALF_W := 1.7
const HEIGHT := 3.0

var w
var wall_mat: StandardMaterial3D
var floor_mat: StandardMaterial3D
var rib_mat: StandardMaterial3D

func solid_to(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	w.Kit.block(b, Vector3.ZERO, size, m)
	b.position = pos
	parent.add_child(b)
	return b

# A point inside the tunnel: `lateral` metres to the left of the centreline at
# depth z (the corridor bends, so props and lamps are placed along it).
func along(z: float, lateral: float, y := 0.0) -> Vector3:
	for i in POINTS.size() - 1:
		var a: Vector2 = POINTS[i]
		var b: Vector2 = POINTS[i + 1]
		if z <= a.y and z >= b.y:
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			var t := (z - a.y) / (b.y - a.y)
			var c: Vector2 = a.lerp(b, t) + n * lateral
			return Vector3(c.x, y, c.y)
	return Vector3(0.0, y, z)

func lamp(pos: Vector3, color: Color, light_range := 5.0, energy := 0.9) -> void:
	var l: OmniLight3D = w.lamp(pos, color, light_range)
	l.set_meta("base", energy)
	l.light_energy = energy

# One straight stretch of corridor per leg of the path, built from thick slabs
# that overlap into the neighbouring stretch so the bends close with no gaps.
func tunnel(points: Array, half_w: float, height: float) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var d := b - a
		var ln := d.length()
		var seg := Node3D.new()
		seg.name = "Stretch%d" % i
		seg.position = Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
		seg.rotation.y = atan2(d.x, d.y)
		w.world.add_child(seg)
		var L := ln + 1.1
		# floor and ceiling slabs
		solid_to(seg, Vector3(0.0, -0.15, 0.0), Vector3(half_w * 2.0 + 0.9, 0.3, L), floor_mat)
		solid_to(seg, Vector3(0.0, height + 0.15, 0.0), Vector3(half_w * 2.0 + 0.9, 0.3, L), wall_mat)
		# side walls with a low stone plinth at their foot
		for s in [-1.0, 1.0]:
			solid_to(seg, Vector3(s * (half_w + 0.17), height * 0.5, 0.0), Vector3(0.34, height, L), wall_mat)
			w.Kit.block(seg, Vector3(s * (half_w - 0.13), 0.14, 0.0), Vector3(0.28, 0.28, L), rib_mat)
		# the water channel down the middle of the floor, between two curbs
		w.Kit.block(seg, Vector3(0.0, 0.045, 0.0), Vector3(0.62, 0.025, L), w.Kit.water())
		for s in [-1.0, 1.0]:
			w.Kit.block(seg, Vector3(s * 0.40, 0.075, 0.0), Vector3(0.13, 0.15, L), rib_mat)
		# ribs and pointed arches along the stretch
		var count: int = maxi(1, int(ln / 3.4))
		for k in count:
			var z := -ln * 0.5 + (k + 0.5) * ln / count
			for s in [-1.0, 1.0]:
				w.Kit.block(seg, Vector3(s * (half_w - 0.1), height * 0.5, z), Vector3(0.3, height, 0.34), rib_mat)
			w.Kit.block(seg, Vector3(0.0, height - 0.06, z), Vector3(half_w * 2.0, 0.22, 0.34), rib_mat)
			w.Kit.arch(seg, z, half_w * 2.0 - 0.12, height - 0.8, 0.5, rib_mat, 0.3)

func build(owner) -> void:
	w = owner
	wall_mat = w.Kit.pbr("stone_wall", Color(0.42, 0.38, 0.34), 0.45)
	floor_mat = w.Kit.pbr("cobble_path", Color(0.45, 0.42, 0.38), 0.5)
	rib_mat = w.Kit.pbr("old_brick", Color(0.62, 0.5, 0.4), 0.55)

	tunnel(POINTS, HALF_W, HEIGHT)

	# the mouth of the well, behind the player: a sealed wooden hatch under the shaft
	solid_to(w.world, Vector3(0, 1.5, 8.25), Vector3(4.6, 3.6, 0.5), wall_mat)
	var hatch := Node3D.new()
	hatch.position = Vector3(0, 0, 8.0)
	w.world.add_child(hatch)
	w.Kit.arch(hatch, 0.0, 3.2, 2.2, 0.7, rib_mat, 0.45)
	w.Kit.block(hatch, Vector3(0, 1.2, 0.06), Vector3(2.4, 2.4, 0.12), w.Kit.pbr("aged_wood", Color(0.36, 0.28, 0.2), 0.8))
	for by in [0.45, 1.1, 1.75]:
		w.Kit.block(hatch, Vector3(0, by, 0.13), Vector3(2.5, 0.1, 0.08), w.Kit.pbr("aged_wood", Color(0.2, 0.15, 0.1), 0.8))
	for bx in [-0.7, 0.0, 0.7]:
		w.Kit.block(hatch, Vector3(bx, 1.2, 0.14), Vector3(0.09, 2.3, 0.06), w.Kit.pbr("aged_wood", Color(0.2, 0.15, 0.1), 0.8))
	w.Kit.cylinder(hatch, Vector3(0, 1.25, 0.2), 0.12, 0.12, 0.12, w.Kit.flat(Color(0.2, 0.16, 0.1)), 12)

	# end wall behind the exit door
	solid_to(w.world, Vector3(0, 1.5, -56.25), Vector3(4.6, 3.6, 0.5), wall_mat)

	# a few sparse, dim lamps so the dark does the work
	lamp(Vector3(0, 2.3, 2.0), Color(1.0, 0.58, 0.3), 5.5, 0.85)
	lamp(Vector3(1.2, 2.3, -9.0), Color(1.0, 0.58, 0.3), 5.0, 0.7)
	lamp(Vector3(4.3, 2.3, -17.5), Color(1.0, 0.58, 0.3), 5.0, 0.75)
	lamp(Vector3(-2.8, 2.3, -27.0), Color(1.0, 0.58, 0.3), 5.0, 0.8)
	lamp(along(-35.0, 0.6, 2.3), Color(1.0, 0.58, 0.3), 5.0, 0.7)
	lamp(Vector3(2.4, 2.3, -43.0), Color(1.0, 0.58, 0.3), 5.0, 0.75)
	lamp(Vector3(0, 2.3, -51.0), Color(0.55, 0.62, 0.85), 6.0, 0.9)

	# ocasional ceiling shafts of cold light
	for p in [Vector3(0, 2.97, -2.0), Vector3(2.8, 2.97, -21.0), Vector3(0.4, 2.97, -37.0), Vector3(0, 2.97, -49.0)]:
		w.Kit.cylinder(w.world, p, 0.34, 0.34, 0.05, w.glow(Color(0.42, 0.5, 0.8)))

	# --- the fissure in the eastern wall: a black split with cold light behind it
	var crack_at: Vector3 = along(-44.5, 1.76, 1.15)
	_crack(crack_at)

	# --- story objects
	w.pickup_item("tape2", along(-3.2, -1.35, 0.07), Vector3(0.34, 0.1, 0.24), "برداشتن نوار دوم",
		"صدای خش‌دار نوار:\n«فکر نمی‌کنم آن‌ها بخواهند وارد دنیای ما شوند.\nآن شب، ما وارد دنیای آن‌ها شدیم. آب فقط مسیر بود.»")
	w.note("confession", along(-22.9, -1.3, 0.07), Vector3(0.3, 0.1, 0.24), "خواندن یادداشت بی‌بی سکینه",
		"«من دیدم و چهل سال ساکت ماندم.»\n\n— بی‌بی سکینه")
	w.use("echo", crack_at + Vector3(-0.06, -0.05, 0.0), Vector3(0.3, 2.1, 0.95), Color(0.02, 0.02, 0.03), "گوش دادن به شکاف", func():
		w.listen("echo", "صدای مادرت: «یونس، شب‌ها با آب بازی نکن.»\nپشت آن، بچه‌ای مادرش را صدا می‌زند."))
	# a few scattered objects of the people who once drew water here
	w.Kit.prop(w.world, "pot", along(0.5, 1.25), 0.4, 1.0)
	w.Kit.prop(w.world, "vase", along(-9.87, -1.35), 0.0, 0.9)
	w.Kit.prop(w.world, "barrel", along(-24.1, 1.25), 0.0, 0.9)
	w.Kit.prop(w.world, "crate", along(-30.0, -0.95, 0.17 * 0.9), 0.4, 0.9)

	w.use("qanat_exit", Vector3(0, 1.15, -55.7), Vector3(1.4, 2.4, 0.16), Color(0.15, 0.15, 0.18), "پیش رفتن", func():
		w.goto(4))

	w.dust(Vector3(1.5, 1.0, -20), 60, Color(0.55, 0.6, 0.65))

	w.shot_spots[3] = [
		[Vector3(0, 1.3, 5.0), Vector3(0, 1.4, -6.0)],
		[Vector3(2.2, 1.3, -10.0), Vector3(4.5, 1.4, -16.0)],
		[Vector3(4.4, 1.3, -15.4), Vector3(1.0, 1.4, -20.0)],
		[Vector3(-0.5, 1.3, -22.0), Vector3(-3.0, 1.4, -28.0)],
		[Vector3(1.0, 1.3, -35.0), Vector3(2.5, 1.4, -42.0)],
		[Vector3(2.4, 1.3, -42.6), Vector3(4.0, 1.2, -44.2)],
		[Vector3(0, 1.3, -48.0), Vector3(0, 1.4, -56.0)]
	]
	w.player.position = Vector3(0, 1.0, 6.6)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0

# A visible fissure in the tunnel wall: a tall black split, cold light bleeding
# from behind it, and thin wet edges catching that light.
func _crack(at: Vector3) -> void:
	var dark: StandardMaterial3D = w.Kit.flat(Color(0.004, 0.005, 0.008))
	w.Kit.block(w.world, at, Vector3(0.1, 2.1, 0.34), dark)
	w.Kit.block(w.world, at + Vector3(0, 0.95, 0.02), Vector3(0.1, 0.34, 0.2), dark)
	w.Kit.block(w.world, at + Vector3(0, -0.85, -0.04), Vector3(0.1, 0.5, 0.22), dark)
	var edge: StandardMaterial3D = w.glow(Color(0.42, 0.52, 0.85))
	for s in [-1.0, 1.0]:
		var e: MeshInstance3D = w.Kit.block(w.world, at + Vector3(-0.06, 0.0, s * 0.19), Vector3(0.03, 2.1, 0.025), edge)
		e.rotation.x = s * 0.06
	w.Kit.block(w.world, at + Vector3(-0.06, 0.0, 0.0), Vector3(0.02, 2.0, 0.012), w.glow(Color(0.5, 0.6, 0.9)))
	var l: OmniLight3D = w.lamp(at + Vector3(-0.55, 0.1, 0.0), Color(0.42, 0.52, 0.9), 3.6)
	l.set_meta("base", 0.8)
	# cold mist seeping out of the split
	var p := CPUParticles3D.new()
	p.amount = 18
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.05, 0.7, 0.14)
	p.position = at + Vector3(-0.2, 0.0, 0.0)
	p.gravity = Vector3(-0.04, 0.03, 0.0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	var m := StandardMaterial3D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.65, 0.9, 0.16))
	g.set_color(1, Color(0.55, 0.65, 0.9, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = m
	p.mesh = quad
	w.world.add_child(p)
