extends RefCounted
# Chapter 4 — the endless qanat: a long, too-quiet underground water tunnel
# that should be shorter than it is. Waypoint path, ribbed arches, water channel.

const Props := preload("res://scripts/world/props.gd")
const POINTS := [Vector2(0, 8), Vector2(0, -4), Vector2(4.5, -16), Vector2(-3.0, -28), Vector2(2.5, -42), Vector2(0, -56)]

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

func lamp(pos: Vector3, color: Color, light_range := 5.0, energy := 0.9) -> void:
	var l: OmniLight3D = w.lamp(pos, color, light_range)
	l.set_meta("base", energy)
	l.light_energy = energy

func corridor(a: Vector2, b: Vector2, width := 3.4, height := 3.0) -> Node3D:
	var n := Node3D.new()
	var mid := (a + b) * 0.5
	n.position = Vector3(mid.x, 0.0, mid.y)
	var d := b - a
	n.rotation.y = atan2(d.x, d.y)
	w.world.add_child(n)
	var ln := d.length()
	# floor, ceiling, walls
	solid_to(n, Vector3(0, -0.2, 0), Vector3(width + 0.9, 0.4, ln + 0.9), floor_mat)
	solid_to(n, Vector3(0, height + 0.25, 0), Vector3(width + 0.9, 0.5, ln + 0.9), wall_mat)
	for s in [-1.0, 1.0]:
		solid_to(n, Vector3(s * (width * 0.5 + 0.2), height * 0.5, 0), Vector3(0.4, height + 0.6, ln + 0.9), wall_mat)
	# ribs and pointed arches every few metres
	var count: int = maxi(1, int(ln / 3.4))
	for i in count:
		var z := -ln * 0.5 + (i + 0.5) * ln / count
		for s in [-1.0, 1.0]:
			w.Kit.block(n, Vector3(s * (width * 0.5 - 0.1), height * 0.5, z), Vector3(0.28, height, 0.34), rib_mat)
		w.Kit.block(n, Vector3(0, height - 0.05, z), Vector3(width, 0.2, 0.34), rib_mat)
		w.Kit.arch(n, z, width - 0.15, height - 0.75, 0.45, rib_mat, 0.3)
	# the water channel running down the middle with stone curbs
	var water: MeshInstance3D = w.Kit.block(n, Vector3(0, 0.015, 0), Vector3(0.6, 0.035, ln + 0.6), w.Kit.water())
	water.material_override = w.Kit.water()
	for s in [-1.0, 1.0]:
		w.Kit.block(n, Vector3(s * 0.42, 0.045, 0), Vector3(0.16, 0.09, ln + 0.6), rib_mat)
	return n

func build(owner) -> void:
	w = owner
	wall_mat = w.Kit.pbr("stone_wall", Color(0.42, 0.38, 0.34), 0.45)
	floor_mat = w.Kit.pbr("cobble_path", Color(0.45, 0.42, 0.38), 0.5)
	rib_mat = w.Kit.pbr("old_brick", Color(0.62, 0.5, 0.4), 0.55)

	for i in POINTS.size() - 1:
		corridor(POINTS[i], POINTS[i + 1])

	# corner pads so the bends close cleanly
	for p in POINTS:
		solid_to(w.world, Vector3(p.x, -0.2, p.y), Vector3(4.6, 0.4, 4.6), floor_mat)
		solid_to(w.world, Vector3(p.x, 3.25, p.y), Vector3(4.6, 0.5, 4.6), wall_mat)

	# end wall behind the exit door
	solid_to(w.world, Vector3(0, 1.5, -57.0), Vector3(4.4, 3.2, 0.4), wall_mat)

	# a few sparse, dim lamps so the dark does the work
	lamp(Vector3(0, 2.3, 2.0), Color(1.0, 0.58, 0.3), 5.5, 0.85)
	lamp(Vector3(1.2, 2.3, -9.0), Color(1.0, 0.58, 0.3), 5.0, 0.7)
	lamp(Vector3(4.3, 2.3, -17.5), Color(1.0, 0.58, 0.3), 5.0, 0.75)
	lamp(Vector3(-2.8, 2.3, -27.0), Color(1.0, 0.58, 0.3), 5.0, 0.8)
	lamp(Vector3(1.6, 2.3, -35.0), Color(1.0, 0.58, 0.3), 5.0, 0.7)
	lamp(Vector3(2.4, 2.3, -43.0), Color(1.0, 0.58, 0.3), 5.0, 0.75)
	lamp(Vector3(0, 2.3, -51.0), Color(0.55, 0.62, 0.85), 6.0, 0.9)

	# ocasional ceiling shafts of cold light
	for p in [Vector3(0, 3.0, -2.0), Vector3(2.8, 3.0, -21.0), Vector3(0.4, 3.0, -37.0), Vector3(0, 3.0, -49.0)]:
		w.Kit.cylinder(w.world, p, 0.34, 0.34, 0.05, w.glow(Color(0.42, 0.5, 0.8)))

	# --- story objects
	w.pickup_item("tape2", Vector3(-1.35, 0.72, -3.2), Vector3(0.34, 0.1, 0.24), "برداشتن نوار دوم",
		"صدای خش‌دار نوار:\n«فکر نمی‌کنم آن‌ها بخواهند وارد دنیای ما شوند.\nآن شب، ما وارد دنیای آن‌ها شدیم. آب فقط مسیر بود.»")
	w.note("confession", Vector3(-2.55, 0.75, -23.6), Vector3(0.3, 0.1, 0.24), "خواندن یادداشت بی‌بی سکینه",
		"«من دیدم و چهل سال ساکت ماندم.»\n\n— بی‌بی سکینه")
	w.use("echo", Vector3(2.7, 0.85, -41.5), Vector3(0.4, 1.4, 0.9), Color(0.02, 0.02, 0.03), "گوش دادن به شکاف", func():
		w.listen("echo", "صدای مادرت: «یونس، شب‌ها با آب بازی نکن.»\nپشت آن، بچه‌ای مادرش را صدا می‌زند."))
	# a few scattered objects of the people who once drew water here
	w.Kit.prop(w.world, "pot", Vector3(1.5, 0.0, 0.5), 0.4, 1.0)
	w.Kit.prop(w.world, "vase", Vector3(-1.5, 0.0, -13.5), 0.0, 0.9)
	w.Kit.prop(w.world, "barrel", Vector3(3.4, 0.0, -25.0), 0.0, 0.9)
	w.Kit.prop(w.world, "crate", Vector3(-2.2, 0.0, -30.0), 0.4, 0.9)

	w.use("qanat_exit", Vector3(0, 1.15, -55.6), Vector3(1.4, 2.4, 0.16), Color(0.15, 0.15, 0.18), "پیش رفتن", func():
		w.goto(4))

	w.dust(Vector3(1.5, 1.0, -20), 60, Color(0.55, 0.6, 0.65))

	w.shot_spots[3] = [
		[Vector3(0, 1.3, 5.0), Vector3(0, 1.4, -6.0)],
		[Vector3(2.2, 1.3, -10.0), Vector3(4.5, 1.4, -16.0)],
		[Vector3(4.2, 1.3, -16.5), Vector3(-3.0, 1.4, -28.0)],
		[Vector3(-0.5, 1.3, -22.0), Vector3(-3.0, 1.4, -28.0)],
		[Vector3(1.0, 1.3, -35.0), Vector3(2.5, 1.4, -42.0)],
		[Vector3(0, 1.3, -48.0), Vector3(0, 1.4, -56.0)]
	]
	w.player.position = Vector3(0, 1.0, 7.0)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0
