extends RefCounted
# Chapter 3 — the silent public bathhouse of Saraban.
# Changing room, warm corridor, main bathing room with the central pool and
# the three-jug puzzle, maintenance room with the old boiler.

const Props := preload("res://scripts/world/props.gd")
const JAR_NAMES := ["روز", "شب", "بی‌نام"]
const JAR_ROUTES := ["روستا", "زیرزمین", "خزینهٔ قدیمی"]

var w
var rng := RandomNumberGenerator.new()

func mat(tex: String, tint := Color.WHITE, scale := 0.4) -> StandardMaterial3D:
	return w.Kit.pbr(tex, tint, scale)

func wall(pos: Vector3, size: Vector3, material: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	w.Kit.block(b, Vector3.ZERO, size, material)
	b.position = pos
	w.world.add_child(b)
	return b

func light(pos: Vector3, color: Color, light_range := 5.5, energy := 1.2) -> OmniLight3D:
	var l: OmniLight3D = w.lamp(pos, color, light_range)
	l.set_meta("base", energy)
	l.light_energy = energy
	return l

func steam(pos: Vector3, extent: Vector3, amount := 36, alpha := 0.10) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.position = pos
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.18
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.8, 0.86, 0.92, alpha))
	g.set_color(1, Color(0.8, 0.86, 0.92, 0.0))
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
	return p

func build(owner) -> void:
	w = owner
	rng.seed = 21
	var wall_mat := mat("plaster", Color(0.86, 0.82, 0.74), 0.35)
	var wall_dark := mat("plaster", Color(0.62, 0.6, 0.56), 0.35)
	var floor_mat := mat("cobble_path", Color(0.58, 0.54, 0.5), 0.45)
	var wainscot := mat("bath_tile", Color(0.5, 0.56, 0.56), 0.5)
	var timber := mat("aged_wood", Color(0.66, 0.52, 0.38), 0.7)
	var stone_mat := mat("stone_wall", Color(0.75, 0.72, 0.68), 0.5)

	# --- shell: floor, ceilings
	wall(Vector3(0, -0.1, -3.0), Vector3(12.6, 0.2, 28.6), floor_mat)
	# changing room ceiling
	wall(Vector3(0, 3.55, 7.5), Vector3(10.6, 0.25, 7.6), wall_dark)
	# corridor ceiling
	wall(Vector3(0, 3.0, 2.0), Vector3(3.0, 0.25, 4.4), wall_dark)
	# main room ceiling (leave a circular opening under the dome)
	wall(Vector3(0, 4.55, -8.3), Vector3(12.6, 0.25, 3.6), wall_dark)
	wall(Vector3(0, 4.55, -1.8), Vector3(12.6, 0.25, 3.8), wall_dark)
	wall(Vector3(-4.4, 4.55, -5.6), Vector3(3.8, 0.25, 5.6), wall_dark)
	wall(Vector3(4.4, 4.55, -5.6), Vector3(3.8, 0.25, 5.6), wall_dark)
	# maintenance ceiling
	wall(Vector3(0, 2.95, -13.0), Vector3(8.6, 0.25, 6.6), wall_dark)

	# --- terracotta/plaster wainscot band around the rooms
	wall(Vector3(0, 0.6, 11.0), Vector3(12.6, 1.2, 0.3), wainscot)
	wall(Vector3(-5.0, 0.6, 7.5), Vector3(0.3, 1.2, 7.4), wainscot)
	wall(Vector3(5.0, 0.6, 7.5), Vector3(0.3, 1.2, 7.4), wainscot)

	# ================= changing room (z 4..11, x -5..5) =================
	# outer walls
	wall(Vector3(-5.15, 1.75, 7.5), Vector3(0.3, 3.5, 7.4), wall_mat)
	wall(Vector3(5.15, 1.75, 7.5), Vector3(0.3, 3.5, 7.4), wall_mat)
	wall(Vector3(0, 1.75, 11.15), Vector3(10.6, 3.5, 0.3), wall_mat)
	# partition to the corridor (z = 4), opening x -1.3..1.3
	wall(Vector3(-3.15, 1.75, 4.0), Vector3(3.7, 3.5, 0.3), wall_mat)
	wall(Vector3(3.15, 1.75, 4.0), Vector3(3.7, 3.5, 0.3), wall_mat)
	# benches along both sides
	for sx in [-1.0, 1.0]:
		w.Kit.block(w.world, Vector3(sx * 4.4, 0.45, 7.4), Vector3(0.7, 0.1, 4.4), timber)
		for k in [-1.9, 0.0, 1.9]:
			w.Kit.block(w.world, Vector3(sx * 4.4, 0.22, 7.4 + k), Vector3(0.55, 0.44, 0.18), stone_mat)
		# pegs on the wall
		for k in range(5):
			w.Kit.block(w.world, Vector3(sx * 4.85, 1.9, 5.3 + k * 1.1), Vector3(0.12, 0.12, 0.34), timber)
	w.Kit.prop(w.world, "cabinet", Vector3(-3.9, 0.45, 10.12), 0.0, 1.0)
	w.Kit.prop(w.world, "cabinet", Vector3(3.9, 0.45 * 0.95, 10.12), 0.0, 0.95)
	w.Kit.prop(w.world, "barrel", Vector3(3.6, 0.0, 5.0), 0.4, 0.9)
	w.Kit.prop(w.world, "crate", Vector3(-3.4, 0.17 * 0.9, 5.3), 0.2, 0.9)
	light(Vector3(0, 2.7, 7.5), Color(1.0, 0.62, 0.32), 6.0, 1.1)
	w.Kit.block(w.world, Vector3(0, 2.85, 7.5), Vector3(0.12, 0.12, 0.5), timber)
	w.Kit.prop(w.world, "lantern", Vector3(0, 2.55, 7.5), 0.0, 0.7)
	# the way back out to the village
	w.use("bath_exit", Vector3(0, 1.15, 10.8), Vector3(1.3, 2.3, 0.15), Color(0.28, 0.15, 0.07), "بازگشت به روستا", func():
		w.goto(1, "bath"))

	# ================= warm corridor (z 0..4, x -1.3..1.3) =================
	wall(Vector3(-1.45, 1.5, 2.0), Vector3(0.3, 3.0, 4.2), wall_mat)
	wall(Vector3(1.45, 1.5, 2.0), Vector3(0.3, 3.0, 4.2), wall_mat)
	wall(Vector3(0, 2.3, 2.0), Vector3(1.3, 0.22, 4.2), wall_mat)
	light(Vector3(0, 2.1, 2.0), Color(1.0, 0.55, 0.28), 3.6, 0.9)

	# ================= main bathing room (z -10..0, x -6..6) =================
	wall(Vector3(-6.15, 2.25, -5.0), Vector3(0.3, 4.5, 10.4), wall_mat)
	wall(Vector3(6.15, 2.25, -5.0), Vector3(0.3, 4.5, 10.4), wall_mat)
	# south partition (z = 0), opening x -1.3..1.3
	wall(Vector3(-3.65, 2.25, 0.0), Vector3(4.7, 4.5, 0.3), wall_mat)
	wall(Vector3(3.65, 2.25, 0.0), Vector3(4.7, 4.5, 0.3), wall_mat)
	# north partition (z = -10), opening x -1.2..1.2 to maintenance
	wall(Vector3(-3.6, 2.25, -10.0), Vector3(4.8, 4.5, 0.3), wall_mat)
	wall(Vector3(3.6, 2.25, -10.0), Vector3(4.8, 4.5, 0.3), wall_mat)
	# wainscot band in the main room
	wall(Vector3(-5.95, 0.55, -5.0), Vector3(0.16, 1.1, 10.0), wainscot)
	wall(Vector3(5.95, 0.55, -5.0), Vector3(0.16, 1.1, 10.0), wainscot)

	# arched niches: piers + arch pieces against the long walls
	for side in [-1.0, 1.0]:
		for z in [-8.2, -5.0, -1.8]:
			var x: float = side * 5.7
			w.Kit.block(w.world, Vector3(x, 1.45, z), Vector3(0.36, 2.9, 0.5), wall_mat)
		# arches spanning between piers
		for zc in [-6.6, -3.4]:
			for k in range(9):
				var t := float(k) / 8.0
				var ang := PI * t
				var px: float = side * (5.92 - 0.55 * sin(ang) * 0.0)
				var py := 2.0 + 0.9 * sin(ang)
				w.Kit.block(w.world, Vector3(side * 5.9, py, zc - 1.25 + 2.5 * t), Vector3(0.4, 0.22, 0.36), wainscot)

	# --- central pool (khazineh) at (0, -5.6)
	var pool_c := Vector3(0, 0, -5.6)
	var R := 2.1
	for i in 24:
		var a := i * TAU / 24.0
		var p := pool_c + Vector3(cos(a) * R, 0.0, sin(a) * R)
		var rim: MeshInstance3D = w.Kit.block(w.world, p + Vector3(0, 0.24, 0), Vector3(0.62, 0.48, 0.34), stone_mat)
		rim.rotation.y = -a + PI * 0.5
	# water surface (slightly below the rim) and a dark bottom
	w.Kit.cylinder(w.world, pool_c + Vector3(0, 0.02, 0), R - 0.1, R - 0.1, 0.04, w.Kit.flat(Color(0.01, 0.015, 0.02)))
	var surface: MeshInstance3D = w.Kit.cylinder(w.world, pool_c + Vector3(0, 0.2, 0), R - 0.12, R - 0.12, 0.03, w.Kit.water())
	surface.material_override = w.Kit.water()
	# low stone step around the pool
	for i in 24:
		var a2 := i * TAU / 24.0
		var p2 := pool_c + Vector3(cos(a2) * (R + 0.75), 0.0, sin(a2) * (R + 0.75))
		var stepm: MeshInstance3D = w.Kit.block(w.world, p2 + Vector3(0, 0.08, 0), Vector3(0.7, 0.16, 0.3), stone_mat)
		stepm.rotation.y = -a2 + PI * 0.5

	# dome over the pool with three cold skylights
	var dome := SphereMesh.new()
	dome.radius = 2.8
	dome.height = 2.8
	dome.is_hemisphere = true
	w.Kit.mesh(w.world, dome, Vector3(0, 4.5, -5.6), wall_dark)
	for zz in [-6.6, -5.6, -4.6]:
		w.Kit.cylinder(w.world, Vector3(0, 5.1, zz), 0.34, 0.34, 0.06, w.glow(Color(0.42, 0.52, 0.85)))
	light(Vector3(0, 3.6, -5.6), Color(0.42, 0.5, 0.85), 7.0, 1.1)
	steam(Vector3(0, 0.4, -5.6), Vector3(1.7, 0.05, 1.7), 40, 0.11)
	light(Vector3(0, 2.9, -2.4), Color(1.0, 0.62, 0.32), 5.0, 1.0)

	# wall lamps (small warm sconces)
	for p in [Vector3(-5.7, 2.35, -2.2), Vector3(5.7, 2.35, -2.2), Vector3(-5.7, 2.35, -8.9), Vector3(5.7, 2.35, -8.9)]:
		w.Kit.prop(w.world, "lantern", p, 0.0, 0.7)
		light(p + Vector3(0, 0.05, 0), Color(1.0, 0.6, 0.3), 4.5, 1.0)

	# --- the inscription (clue)
	w.note("clue", Vector3(-5.62, 1.55, -8.2), Vector3(0.12, 0.8, 1.4), "خواندن کتیبه",
		"آبِ روز سهم خانه‌هاست.\nآبِ شب سهم پایین‌نشینان.\nکوزه‌ی بی‌نام راهی را به یاد دارد که دیگران فراموش کرده‌اند.")

	# --- three water jugs lined up before the pool
	for i in 3:
		var jx := -2.3 + i * 2.3
		var jz := -2.1
		var item: Interactable = w.use("jar%d" % i, Vector3(jx, 0.42, jz), Vector3(0.62, 0.86, 0.62), Color(0.55, 0.27, 0.15), "", jar_turn.bind(i))
		item.get_child(0).hide()
		var clay: StandardMaterial3D = w.Kit.surface(Color(0.5, 0.26, 0.14), 64, 64, 0.95)
		var belly := SphereMesh.new()
		belly.radius = 0.36
		belly.height = 0.72
		w.Kit.mesh(item, belly, Vector3(0, -0.04, 0), clay)
		w.Kit.cylinder(item, Vector3(0, 0.36, 0), 0.19, 0.14, 0.22, clay)
		w.Kit.cylinder(item, Vector3(0, 0.5, 0), 0.2, 0.17, 0.06, clay)
		jar_prompt(i)

	# the child jinn in its qondāq, lying on the floor by the far wall, visible
	# until the player comes close (world.gd hides it)
	w.ghost = Props.swaddled_child()
	w.ghost.position = Vector3(0.0, 0.015, -8.8)
	w.ghost.rotation = Vector3(0.0, 0.12, 0.0)
	w.world.add_child(w.ghost)
	var rock: Tween = w.ghost.create_tween().set_loops()
	rock.tween_property(w.ghost, "rotation:z", 0.05, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rock.tween_property(w.ghost, "rotation:z", -0.05, 2.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# if the puzzle was already solved before a reload, restore the notebook
	if w.jars == [0, 1, 2] and "book2" not in w.found:
		_place_book2()

	# ================= maintenance room (z -16..-10, x -4..4) =================
	wall(Vector3(-4.15, 1.5, -13.0), Vector3(0.3, 3.0, 6.4), wall_mat)
	wall(Vector3(4.15, 1.5, -13.0), Vector3(0.3, 3.0, 6.4), wall_mat)
	wall(Vector3(0, 1.5, -16.15), Vector3(8.6, 3.0, 0.3), wall_mat)
	# the old boiler
	w.Kit.cylinder(w.world, Vector3(2.9, 0.85, -14.8), 0.75, 0.85, 1.7, w.Kit.flat(Color(0.2, 0.17, 0.14), false), 14)
	w.Kit.cylinder(w.world, Vector3(2.9, 1.75, -14.8), 0.25, 0.25, 0.9, w.Kit.flat(Color(0.14, 0.12, 0.11)), 10)
	# pipes along the walls
	for px in [-3.5, 3.5]:
		w.Kit.block(w.world, Vector3(px, 2.2, -13.0), Vector3(0.14, 0.14, 5.2), w.Kit.flat(Color(0.22, 0.18, 0.15)))
	w.Kit.block(w.world, Vector3(0.0, 1.1, -15.8), Vector3(1.1, 2.2, 0.2), w.Kit.flat(Color(0.16, 0.13, 0.12)))
	for i in 3:
		w.Kit.cylinder(w.world, Vector3(-0.4 + i * 0.4, 1.2, -15.65), 0.09, 0.09, 0.06, w.Kit.flat(Color(0.4, 0.3, 0.18)), 12)
	w.Kit.prop(w.world, "barrel", Vector3(-3.0, 0.0, -11.0), 0.3, 1.0)
	w.Kit.prop(w.world, "crate", Vector3(-3.1, 0.0, -12.0), 0.1, 0.9)
	light(Vector3(0, 2.4, -13.0), Color(0.55, 0.62, 0.85), 4.5, 0.85)
	w.use("boiler", Vector3(2.5, 0.9, -14.4), Vector3(0.6, 1.4, 0.6), Color(0.3, 0.2, 0.15), "گوش دادن به دریچه", func():
		w.listen("boiler", "پشت دریچه، کودکی آرام گریه می‌کند."))

	w.shot_spots[2] = [
		[Vector3(0, 1.25, 9.2), Vector3(0, 1.6, 4.0)],
		[Vector3(0, 1.25, 3.0), Vector3(0, 1.5, -1.0)],
		[Vector3(0, 1.45, -0.4), Vector3(0, 1.0, -5.6)],
		[Vector3(3.8, 1.45, -7.8), Vector3(0, 1.0, -5.6)],
		[Vector3(1.6, 1.25, -3.4), Vector3(0, 0.55, -5.8)],
		[Vector3(0, 1.3, -11.0), Vector3(2.8, 0.8, -14.8)],
		[Vector3(-3.4, 1.4, 8.6), Vector3(0, 1.2, 5.2)],
		[Vector3(0.5, 0.95, -7.0), Vector3(0.0, 0.10, -8.8)]
	]
	# player spawn: just inside the door, facing the corridor
	w.player.position = Vector3(0, 1.0, 9.2)
	w.player.rotation = Vector3.ZERO
	w.player.camera.rotation = Vector3.ZERO
	w.player.pitch = 0.0

# ---------------------------------------------------------------- jar puzzle

func jar_prompt(i: int) -> void:
	if w.items.has("jar%d" % i):
		w.items["jar%d" % i].prompt = "کوزه‌ی %s: %s  (چرخاندن)" % [JAR_NAMES[i], JAR_ROUTES[w.jars[i]]]

func jar_turn(i: int) -> void:
	w.jars[i] = (w.jars[i] + 1) % 3
	jar_prompt(i)
	w.sfx("objects/jar_move.ogg", Vector3(-2.3 + i * 2.3, 0.4, -2.1), -3.0)
	if w.jars == [0, 1, 2] and not w.items.has("book2"):
		w.sfx("water/stone_slide.ogg", Vector3(0, 0.5, -3.0), -2.0)
		if w.main and w.main.audio:
			w.main.audio.play("water/water_channel_loop.ogg", -4.0)
		w.toast("سنگی جابه‌جا شد. آب راه خودش را پیدا کرد.")
		_place_book2()
		_after_solve()

func _place_book2() -> void:
	w.note("book2", Vector3(0, 0.55, -3.3), Vector3(0.36, 0.12, 0.28), "خواندن دفترچه‌ی دوم",
		"«آن شب، فکر می‌کردم فقط آب را به جریان انداخته‌ام...\nمریم زودتر از من فهمید که آن صداها صدای دشمن نیستند.»\n\nدر آب، تصویرت تکان نمی‌خورد. کودکی پشت سرت ایستاده.", func():
			_after_book2())

func _after_solve() -> void:
	await w.get_tree().create_timer(0.8, false).timeout
	if w.level != 2:
		return
	_jumpscare()

func _jumpscare() -> void:
	await w.get_tree().create_timer(0.25, false).timeout
	if w.level != 2 or w.player == null:
		return
	# the swaddled child, thrown at the lens: head end toward the camera
	var g: Node3D = Props.swaddled_child(2.1)
	g.position = Vector3(0.0, -0.30, -0.92)
	g.rotation = Vector3(0.0, 0.0, 0.1)
	w.player.camera.add_child(g)
	if w.main and w.main.audio:
		# the real thing: a sub-bass impact and a distorted roar, not a cartoon scream
		w.main.audio.play("supernatural/jumpscare_demon.ogg", 1.5, 1.0)
		w.main.audio.play("supernatural/jumpscare_stinger.ogg", -9.0, 0.7)
	for pitch in [0.82, 1.0]:
		var growl := AudioStreamPlayer.new()
		var s: AudioStream = null
		if w.main and w.main.audio:
			s = w.main.audio.stream_of("supernatural/jumpscare_demon.ogg")
		if s != null:
			growl.stream = s
			growl.pitch_scale = pitch
			growl.volume_db = -4.0
			growl.bus = "Ambience"
			g.add_child(growl)
			growl.play()
	var rush := g.create_tween().set_parallel(true)
	rush.tween_property(g, "position:z", -0.46, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	rush.tween_property(g, "rotation:z", -0.16, 0.85)
	rush.tween_property(g, "rotation:x", 0.18, 0.85)
	await w.get_tree().create_timer(1.25, false).timeout
	if is_instance_valid(g):
		g.queue_free()

func _after_book2() -> void:
	w.refresh_objective()
	w.save_game()
