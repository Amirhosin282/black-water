extends RefCounted
# Chapter 5 — Black Water: the vast underground chamber with the pool that has
# no ordinary reflection, Rahman's final notebook, Maryam's letter and the choice.

const Props := preload("res://scripts/world/props.gd")

var w
var wall_mat: StandardMaterial3D
var floor_mat: StandardMaterial3D
var pillar_mat: StandardMaterial3D

func solid_to(parent: Node3D, pos: Vector3, size: Vector3, m: Material, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	w.Kit.block(b, Vector3.ZERO, size, m)
	b.position = pos
	b.rotation.y = yaw
	parent.add_child(b)
	return b

func lamp(pos: Vector3, color: Color, light_range := 12.0, energy := 1.0) -> void:
	var l: OmniLight3D = w.lamp(pos, color, light_range)
	l.set_meta("base", energy)
	l.light_energy = energy

func build(owner) -> void:
	w = owner
	wall_mat = w.Kit.pbr("stone_wall", Color(0.3, 0.3, 0.36), 0.4)
	floor_mat = w.Kit.pbr("cobble_path", Color(0.28, 0.28, 0.33), 0.5)
	pillar_mat = w.Kit.pbr("plaster", Color(0.34, 0.34, 0.4), 0.4)

	var R := 16.0
	# floor + ceiling discs
	w.Kit.cylinder(w.world, Vector3(0, -0.2, 0), R + 0.8, R + 0.8, 0.4, floor_mat, 32)
	var floor_body := StaticBody3D.new()
	var fc := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = R + 0.6
	cyl.height = 0.4
	fc.shape = cyl
	floor_body.add_child(fc)
	floor_body.position = Vector3(0, -0.2, 0)
	w.world.add_child(floor_body)
	w.Kit.cylinder(w.world, Vector3(0, 9.2, 0), R + 0.8, R + 0.8, 0.5, w.Kit.flat(Color(0.02, 0.025, 0.04)), 32)

	# ring wall, with a gap at the south for the entrance
	var segs := 22
	for i in segs:
		var a := i * TAU / segs
		if absf(angle_difference(a, PI * 0.5)) < 0.22:
			continue  # entrance gap (south, +z)
		var p := Vector3(cos(a) * R, 4.5, sin(a) * R)
		var piece := solid_to(w.world, p, Vector3(2.0 * TAU * R / segs + 0.6, 9.0, 0.7), wall_mat)
		piece.rotation.y = -a + PI * 0.5

	# entrance passage (south)
	solid_to(w.world, Vector3(-2.1, 3.0, R + 2.0), Vector3(4.6, 6.0, 4.4), wall_mat)
	solid_to(w.world, Vector3(0, 0.0, R + 2.0), Vector3(5.0, 0.4, 4.6), floor_mat)
	solid_to(w.world, Vector3(0, 6.2, R + 2.0), Vector3(5.0, 0.4, 4.6), wall_mat)
	solid_to(w.world, Vector3(0, 3.0, R + 4.3), Vector3(4.6, 6.0, 0.4), wall_mat)

	# pillars in a ring, one missing
	for i in 16:
		if i == 4:
			continue
		var a := i * TAU / 16.0
		var px := cos(a) * 10.6
		var pz := sin(a) * 10.6
		w.Kit.cylinder(w.world, Vector3(px, 4.2, pz), 0.48, 0.58, 8.4, pillar_mat, 12)
		w.Kit.block(w.world, Vector3(px, 0.35, pz), Vector3(1.5, 0.7, 1.5), pillar_mat)
		w.Kit.block(w.world, Vector3(px, 8.1, pz), Vector3(1.4, 0.5, 1.4), pillar_mat)
		var pb := StaticBody3D.new()
		var pcs := CollisionShape3D.new()
		pcs.shape = CylinderShape3D.new()
		pcs.shape.radius = 0.62
		pcs.shape.height = 8.4
		pb.add_child(pcs)
		pb.position = Vector3(px, 4.2, pz)
		w.world.add_child(pb)

	# --- the black pool
	var pool_r := 5.8
	var black: ShaderMaterial = w.Kit.black_water()
	var pool: MeshInstance3D = w.Kit.cylinder(w.world, Vector3(0, 0.02, 0), pool_r, pool_r, 0.04, black, 40)
	pool.material_override = black
	# rim stones
	for i in 30:
		var a := i * TAU / 30.0
		var p := Vector3(cos(a) * (pool_r + 0.35), 0.3, sin(a) * (pool_r + 0.35))
		var rim: MeshInstance3D = w.Kit.block(w.world, p, Vector3(0.72, 0.6, 0.42), w.Kit.pbr("stone_wall", Color(0.55, 0.55, 0.6), 0.5))
		rim.rotation.y = -a + PI * 0.5
	# a low step ring
	for i in 30:
		var a := i * TAU / 30.0
		var p := Vector3(cos(a) * (pool_r + 1.35), 0.09, sin(a) * (pool_r + 1.35))
		var st: MeshInstance3D = w.Kit.block(w.world, p, Vector3(0.9, 0.18, 0.5), w.Kit.pbr("cobble_path", Color(0.35, 0.35, 0.4), 0.5))
		st.rotation.y = -a + PI * 0.5
	lamp(Vector3(0, 7.0, 0), Color(0.5, 0.66, 1.0), 30.0, 2.4)
	lamp(Vector3(0, 2.6, -8.5), Color(0.32, 0.48, 0.85), 14.0, 1.3)
	lamp(Vector3(-9.0, 3.4, 5.0), Color(0.38, 0.5, 0.8), 14.0, 1.1)
	lamp(Vector3(9.0, 3.4, 5.0), Color(0.38, 0.5, 0.8), 14.0, 1.1)
	lamp(Vector3(0, 3.2, 12.0), Color(0.4, 0.52, 0.8), 12.0, 0.9)
	lamp(Vector3(-9.0, 2.2, -8.0), Color(0.3, 0.42, 0.75), 12.0, 0.9)
	lamp(Vector3(9.0, 2.2, -8.0), Color(0.3, 0.42, 0.75), 12.0, 0.9)

	# faint, half-seen silhouettes of the other side
	for i in 5:
		var sx := -6.6 + i * 3.3
		var sz := -12.4 - (i % 2) * 1.2
		var shade: StandardMaterial3D = w.Kit.flat(Color(0.012, 0.014, 0.02))
		w.Kit.block(w.world, Vector3(sx, 1.6, sz), Vector3(1.0, 3.2, 0.5), shade)
		w.Kit.block(w.world, Vector3(sx + 0.5, 3.3, sz), Vector3(1.6, 0.3, 0.6), shade)
	for i in 3:
		var g: Node3D = Props.jinn()
		g.position = Vector3(-2.8 + i * 2.8, 1.25, -9.6)
		g.scale = Vector3.ONE * 0.8
		w.world.add_child(g)

	# --- the final objects
	w.note("book3", Vector3(2.4, 0.62, 4.9), Vector3(0.4, 0.18, 0.3), "خواندن آخرین دفترچه",
		"«آن شب رفتم تا دخترم را نجات دهم.\nمریم از من خواست آن‌ها را نجات دهم.\n\nیونس، از تو نمی‌خواهم اشتباه مرا جبران کنی؛\nفقط تصمیمی بگیر که من نتوانستم بگیرم.»\n\n— رحمـان")
	w.note("letter", Vector3(-11.4, 0.14, 2.4), Vector3(0.34, 0.1, 0.26), "خواندن نامه‌ی مریم",
		"«من از آن‌ها نمی‌ترسم.\nاز این می‌ترسم که هیچ‌وقت نفهمیم که با آن‌ها چه کرده‌ایم.»\n\n— مریم")

	# the two secondary valves on the pool's rim
	w.use("valve-1", Vector3(-5.3, 0.85, 2.6), Vector3(0.45, 0.7, 0.45), Color(0.45, 0.3, 0.12), "تنظیم دریچه‌ی فرعی غربی", func():
		w.remember("valve-1")
		w.sfx("water/valve_turn.ogg", player_pos(), -2.0)
		w.read("دریچه‌ی فرعی غربی روی مسیر قدیمی قنات چرخید."))
	w.use("valve1", Vector3(5.3, 0.85, 2.6), Vector3(0.45, 0.7, 0.45), Color(0.45, 0.3, 0.12), "تنظیم دریچه‌ی فرعی شرقی", func():
		w.remember("valve1")
		w.sfx("water/valve_turn.ogg", player_pos(), -2.0)
		w.read("دریچه‌ی فرعی شرقی روی مسیر قدیمی قنات چرخید."))
	for p in [Vector3(-5.3, 0.85, 2.6), Vector3(5.3, 0.85, 2.6)]:
		w.Kit.cylinder(w.world, p, 0.12, 0.2, 0.45, w.Kit.flat(Color(0.36, 0.24, 0.1)), 10)
		w.Kit.block(w.world, p + Vector3(0, 0.26, 0), Vector3(0.5, 0.08, 0.08), w.Kit.flat(Color(0.36, 0.24, 0.1)))
	w.use("choice", Vector3(0, 0.8, -7.0), Vector3(1.6, 1.2, 0.5), Color(0.2, 0.22, 0.26), "تصمیم نهایی درباره‌ی دریچه", w.decide)

	w.dust(Vector3(12, 3.5, 12), 100, Color(0.5, 0.55, 0.7))

	w.shot_spots[4] = [
		[Vector3(1.35, 1.3, R + 1.0), Vector3(0, 2.5, 0.0)],
		[Vector3(0, 1.4, 7.6), Vector3(0, 0.4, 0.0)],
		[Vector3(-9.0, 1.4, 0.0), Vector3(0, 1.5, -3.0)],
		[Vector3(0, 1.4, -7.0), Vector3(0, 1.0, -12.0)],
		[Vector3(3.0, 1.4, -8.0), Vector3(0, 0.6, 0.0)]
	]
	w.player.position = Vector3(1.35, 1.0, R + 1.6)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0

func player_pos() -> Vector3:
	return w.player.position if w.player else Vector3.ZERO
