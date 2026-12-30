extends RefCounted
# Pickup items (books, photographs, tapes, key) and the two figures —
# Bi Bi Sakineh and the child of the inhabitants below.

const Kit := preload("res://scripts/world/kit.gd")

static func flat(c: Color, glow := false) -> StandardMaterial3D:
	return Kit.flat(c, glow)

static func ball(p: Node, pos: Vector3, r: float, m: Material) -> void:
	Kit.ball(p, pos, r, m)

static func _capsule(p: Node, pos: Vector3, r: float, h: float, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 8
	return Kit.mesh(p, c, pos, m)

static func _torus(p: Node, pos: Vector3, inner: float, outer: float, m: Material) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 14
	return Kit.mesh(p, t, pos, m)

static func _skin(seed_tone := Color(0.58, 0.41, 0.31)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = seed_tone
	m.roughness = 0.78
	m.metallic_specular = 0.35
	return m

static func _cloth(c: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

# ---------------------------------------------------------------- pickup items

# Builds the visual mesh for a pickup item on the given Interactable.
# Returns false for unknown ids.
static func item(p: Node3D, id: String) -> bool:
	if id.begins_with("book"):
		var cover_col := Color(0.42, 0.2, 0.12) if id == "book1" else (Color(0.3, 0.24, 0.16) if id == "book2" else Color(0.2, 0.14, 0.11))
		var cover := Kit.surface(cover_col, 64, 64, 0.85)
		Kit.block(p, Vector3(0, -0.025, 0), Vector3(0.34, 0.02, 0.26), cover)
		Kit.block(p, Vector3(0, 0.005, 0.0), Vector3(0.31, 0.04, 0.23), Kit.flat(Color(0.84, 0.78, 0.64)))
		Kit.block(p, Vector3(0, 0.032, 0), Vector3(0.34, 0.016, 0.26), cover)
		Kit.block(p, Vector3(-0.17, 0.0, 0), Vector3(0.022, 0.075, 0.26), Kit.flat(Color(0.16, 0.1, 0.06)))
		Kit.block(p, Vector3(0.0, 0.042, -0.075), Vector3(0.2, 0.004, 0.03), Kit.flat(Color(0.62, 0.48, 0.24)))
		Kit.block(p, Vector3(0.0, 0.042, -0.03), Vector3(0.13, 0.004, 0.015), Kit.flat(Color(0.5, 0.38, 0.2)))
	elif id == "photo":
		var frame := Kit.surface(Color(0.22, 0.13, 0.07), 48, 48, 0.7)
		Kit.block(p, Vector3(0, 0.0, 0), Vector3(0.3, 0.36, 0.028), frame)
		Kit.block(p, Vector3(0, 0.02, 0.016), Vector3(0.24, 0.28, 0.004), Kit.flat(Color(0.66, 0.55, 0.38)))
		# two faded figures on the photograph
		Kit.ball(p, Vector3(-0.045, 0.06, 0.02), 0.035, Kit.flat(Color(0.28, 0.2, 0.14)))
		Kit.block(p, Vector3(-0.045, -0.02, 0.02), Vector3(0.08, 0.13, 0.004), Kit.flat(Color(0.24, 0.17, 0.12)))
		Kit.ball(p, Vector3(0.05, 0.02, 0.02), 0.028, Kit.flat(Color(0.25, 0.18, 0.12)))
		Kit.block(p, Vector3(0.05, -0.04, 0.02), Vector3(0.065, 0.11, 0.004), Kit.flat(Color(0.21, 0.15, 0.1)))
	elif id.begins_with("tape"):
		var shell := Kit.surface(Color(0.1, 0.1, 0.115), 64, 64, 0.5)
		Kit.block(p, Vector3.ZERO, Vector3(0.28, 0.045, 0.18), shell)
		Kit.block(p, Vector3(0, 0.024, -0.03), Vector3(0.22, 0.004, 0.07), Kit.flat(Color(0.82, 0.78, 0.64)))
		Kit.block(p, Vector3(0.02, 0.027, -0.03), Vector3(0.13, 0.003, 0.014), Kit.flat(Color(0.35, 0.28, 0.18)))
		for x in [-0.06, 0.06]:
			Kit.cylinder(p, Vector3(x, 0.026, 0.035), 0.026, 0.026, 0.008, Kit.flat(Color(0.75, 0.76, 0.78)), 16)
			Kit.cylinder(p, Vector3(x, 0.031, 0.035), 0.009, 0.009, 0.006, Kit.flat(Color(0.12, 0.12, 0.13)), 12)
	elif id == "key":
		var metal := Kit.surface(Color(0.4, 0.26, 0.12), 64, 64, 0.45)
		_torus(p, Vector3(0.09, 0.0, 0), 0.025, 0.045, metal).rotation.x = PI * 0.5
		Kit.block(p, Vector3(0.0, 0.0, 0), Vector3(0.14, 0.018, 0.02), metal)
		Kit.block(p, Vector3(-0.05, 0.0, 0.022), Vector3(0.016, 0.018, 0.04), metal)
		Kit.block(p, Vector3(-0.075, 0.0, 0.022), Vector3(0.016, 0.018, 0.04), metal)
	elif id in ["confession", "clue"]:
		Kit.block(p, Vector3.ZERO, Vector3(0.32, 0.02, 0.24), Kit.flat(Color(0.72, 0.66, 0.52)))
		Kit.block(p, Vector3(0.0, 0.011, -0.05), Vector3(0.22, 0.004, 0.02), Kit.flat(Color(0.3, 0.24, 0.18)))
		Kit.block(p, Vector3(0.02, 0.011, -0.01), Vector3(0.18, 0.004, 0.018), Kit.flat(Color(0.3, 0.24, 0.18)))
	elif id == "letter":
		Kit.block(p, Vector3.ZERO, Vector3(0.3, 0.012, 0.22), Kit.flat(Color(0.84, 0.79, 0.66)))
		Kit.block(p, Vector3(0, 0.008, 0), Vector3(0.16, 0.004, 0.02), Kit.flat(Color(0.5, 0.36, 0.2)))
	else:
		return false
	return true

# ---------------------------------------------------------------- figures

# Bi Bi Sakineh, seated on the floor in her chador, hands folded in her lap.
static func sekine(parent: Node) -> Node3D:
	var p := Node3D.new()
	parent.add_child(p)
	var cloth := _cloth(Color(0.05, 0.045, 0.065))
	var cloth2 := _cloth(Color(0.065, 0.058, 0.082))
	var trim := _cloth(Color(0.2, 0.16, 0.12))
	var skin := _skin()

	# the pooled drape of the chador around her on the floor
	var drape := SphereMesh.new()
	drape.radius = 1.0
	drape.height = 2.0
	drape.radial_segments = 28
	drape.rings = 16
	var dp := Kit.mesh(p, drape, Vector3(0, -0.15, -0.02), cloth)
	dp.scale = Vector3(0.5, 0.58, 0.46)
	# lap / knees
	var lap := SphereMesh.new()
	lap.radius = 0.4
	lap.height = 0.5
	lap.radial_segments = 24
	var lp := Kit.mesh(p, lap, Vector3(0, -0.02, 0.2), cloth2)
	lp.scale = Vector3(0.95, 0.55, 0.9)
	# torso and shoulders
	_capsule(p, Vector3(0, 0.42, 0), 0.19, 0.62, cloth2)
	var sh := SphereMesh.new()
	sh.radius = 0.26
	sh.height = 0.36
	sh.radial_segments = 24
	var shn := Kit.mesh(p, sh, Vector3(0, 0.6, 0), cloth)
	shn.scale = Vector3(1.05, 0.72, 0.82)
	# hood
	var hood := SphereMesh.new()
	hood.radius = 0.215
	hood.height = 0.42
	hood.radial_segments = 26
	var hd := Kit.mesh(p, hood, Vector3(0, 0.9, -0.03), cloth)
	hd.scale = Vector3(0.95, 1.12, 0.98)
	# face
	var face := SphereMesh.new()
	face.radius = 0.14
	face.height = 0.3
	face.radial_segments = 26
	face.rings = 16
	var f := Kit.mesh(p, face, Vector3(0, 0.88, 0.09), skin)
	f.scale = Vector3(0.82, 1.05, 0.78)
	# eyes, brows, nose, mouth, wrinkles
	for s in [-1.0, 1.0]:
		ball(p, Vector3(s * 0.045, 0.915, 0.19), 0.02, flat(Color(0.13, 0.1, 0.08)))
		ball(p, Vector3(s * 0.045, 0.915, 0.202), 0.009, flat(Color(0.02, 0.02, 0.02)))
		Kit.block(p, Vector3(s * 0.045, 0.955, 0.18), Vector3(0.055, 0.011, 0.012), flat(Color(0.32, 0.26, 0.22)))
		Kit.block(p, Vector3(s * 0.078, 0.865, 0.17), Vector3(0.045, 0.009, 0.01), flat(Color(0.36, 0.27, 0.21)))
	Kit.block(p, Vector3(0, 0.875, 0.23), Vector3(0.026, 0.075, 0.03), skin)
	Kit.block(p, Vector3(0, 0.82, 0.21), Vector3(0.055, 0.011, 0.012), flat(Color(0.34, 0.19, 0.16)))
	Kit.block(p, Vector3(0, 0.79, 0.195), Vector3(0.075, 0.01, 0.012), flat(Color(0.45, 0.33, 0.27)))
	# the chador framing the face
	for s in [-1.0, 1.0]:
		Kit.block(p, Vector3(s * 0.15, 0.86, 0.06), Vector3(0.06, 0.42, 0.18), cloth)
	Kit.block(p, Vector3(0, 1.07, 0.04), Vector3(0.36, 0.07, 0.22), cloth)
	# the embroidered edge running down the front
	Kit.block(p, Vector3(0.02, 0.64, 0.25), Vector3(0.03, 0.5, 0.02), trim).rotation.z = -0.08
	# arms resting in the lap, hands folded
	for s in [-1.0, 1.0]:
		var arm := _capsule(p, Vector3(s * 0.2, 0.42, 0.12), 0.075, 0.55, cloth2)
		arm.rotation.x = 0.55
		arm.rotation.z = s * 0.18
		ball(p, Vector3(s * 0.07, 0.14, 0.4), 0.05, skin)
	ball(p, Vector3(0.0, 0.13, 0.43), 0.055, skin)
	return p

# The children of the inhabitants below: tall, thin, wet-looking silhouettes.
static func jinn(scale_factor := 1.0) -> Node3D:
	var n := Node3D.new()
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.035, 0.04, 0.05)
	body.roughness = 0.22
	body.metallic_specular = 0.9
	body.rim_enabled = true
	body.rim = 0.55
	body.rim_tint = 0.35
	body.emission_enabled = true
	body.emission = Color(0.02, 0.04, 0.06)
	body.emission_energy_multiplier = 0.6
	var eye := flat(Color(0.82, 0.95, 1.0), true)
	eye.emission_energy_multiplier = 2.4

	# lower body: a trailing column instead of legs
	var tail := CylinderMesh.new()
	tail.top_radius = 0.16
	tail.bottom_radius = 0.34
	tail.height = 0.72
	tail.radial_segments = 20
	Kit.mesh(n, tail, Vector3(0, -0.5, 0), body)
	# torso
	_capsule(n, Vector3(0, -0.05, 0), 0.15, 0.62, body)
	# neck + head
	Kit.cylinder(n, Vector3(0, 0.22, 0), 0.045, 0.06, 0.14, body, 14)
	var head := SphereMesh.new()
	head.radius = 0.155
	head.height = 0.34
	head.radial_segments = 28
	head.rings = 16
	var hn := Kit.mesh(n, head, Vector3(0, 0.38, 0.01), body)
	hn.scale = Vector3(0.92, 1.1, 0.95)
	# long thin arms
	for s in [-1.0, 1.0]:
		var arm := _capsule(n, Vector3(s * 0.22, -0.12, 0.02), 0.045, 0.95, body)
		arm.rotation.z = s * 0.16
		arm.rotation.x = 0.08
		ball(n, Vector3(s * 0.285, -0.62, 0.06), 0.055, body)
		# long fingers
		for k in 3:
			Kit.block(n, Vector3(s * 0.285 + (k - 1) * 0.025, -0.7, 0.06), Vector3(0.015, 0.12, 0.015), body)
	# eyes and mouth
	for s in [-1.0, 1.0]:
		ball(n, Vector3(s * 0.055, 0.41, 0.14), 0.026, eye)
		ball(n, Vector3(s * 0.055, 0.41, 0.155), 0.01, flat(Color(0.02, 0.02, 0.02)))
	Kit.block(n, Vector3(0, 0.31, 0.145), Vector3(0.075, 0.032, 0.02), flat(Color(0.2, 0.02, 0.02), true))
	n.scale = Vector3.ONE * scale_factor
	return n
