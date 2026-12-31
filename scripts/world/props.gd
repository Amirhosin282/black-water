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
# The human figures are real scanned avatars (Microsoft Rocketbox, MIT licence,
# converted from FBX to glTF): Bi Bi Sakineh in a black chador, the wet jinn and
# the child. Their materials are re-bound here to the game's own textures.

static func _load_scene(path: String) -> PackedScene:
	if ResourceLoader.exists(path):
		return load(path)
	return null

static func _tex_mat(path: String, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.roughness = rough
	m.metallic_specular = 0.25
	return m

# Transform of `node` relative to `ancestor` (accumulated local transforms).
static func _rel_transform(node: Node3D, ancestor: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

static func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var found := _find_skeleton(c)
		if found != null:
			return found
	return null

static func _find_bone(skel: Skeleton3D, wanted: String) -> int:
	for i in skel.get_bone_count():
		if skel.get_bone_name(i) == wanted:
			return i
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).findn(wanted) >= 0:
			return i
	return -1

# Rotate an arm bone so the limb hangs down (the avatars ship in a T-pose).
# The Rocketbox skeletons are Z-up in skeleton space, so "up" is derived from
# the pelvis->head vector rather than assumed.
static func _lower_arms(model: Node, spread: float, bend := 0.0) -> Skeleton3D:
	var skel := _find_skeleton(model)
	if skel == null:
		return null
	var pelvis := _find_bone(skel, "Pelvis")
	var head := _find_bone(skel, "Head")
	if pelvis < 0 or head < 0:
		return skel
	var up := (skel.get_bone_global_rest(head).origin - skel.get_bone_global_rest(pelvis).origin).normalized()
	for side in ["L", "R"]:
		_lower_arm(skel, side, spread, bend, up)
	return skel

static func _lower_arm(skel: Skeleton3D, side: String, spread: float, bend: float, up: Vector3) -> void:
	var upper := _find_bone(skel, side + " UpperArm")
	var fore := _find_bone(skel, side + " Forearm")
	if upper < 0 or fore < 0:
		return
	var gb := skel.get_bone_global_rest(upper)
	var gc := skel.get_bone_global_rest(fore)
	var cur := (gc.origin - gb.origin).normalized()
	var out := cur - up * cur.dot(up)
	if out.length() < 0.01:
		out = cur.cross(up)
	out = out.normalized()
	var tgt := (out * spread - up).normalized()
	var axis := cur.cross(tgt)
	if axis.length() < 0.0001:
		return
	var rw := Basis(axis.normalized(), cur.angle_to(tgt))
	var rest := gb.basis.orthonormalized()
	var pose := rest.inverse() * rw * rest
	skel.set_bone_pose_rotation(upper, pose.get_rotation_quaternion())
	if bend != 0.0:
		# elbows: bend the forearm forward so the hands rest in front of the body
		var larm := _find_bone(skel, "L UpperArm")
		var rarm := _find_bone(skel, "R UpperArm")
		if larm < 0 or rarm < 0:
			return
		var lat := (skel.get_bone_global_rest(rarm).origin - skel.get_bone_global_rest(larm).origin).normalized()
		var frw := Basis(lat, bend)
		var frest := gc.basis.orthonormalized()
		var fpose := frest.inverse() * frw * frest
		skel.set_bone_pose_rotation(fore, fpose.get_rotation_quaternion())

# Bi Bi Sakineh: the scanned woman in a black chador, face aged in the texture,
# arms down, a slow breathing sway. Returns the root; the caller positions it.
# `sitting` loads the baked seated variant (kneeling back on her heels in the
# chador) that she holds at home; the standing scan is what waits in the mosque.
static func sekine(parent: Node, sitting := false) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.set_meta("figure", "sakineh_sitting" if sitting else "sakineh")
	# local-space bounds for the overlap audit (the skinned mesh reports its own
	# bounds in the rig's Z-up space, so they are stated here instead)
	root.set_meta("bounds", AABB(Vector3(-0.36, 0.0, -0.30), Vector3(0.72, 1.10, 0.80)) if sitting else AABB(Vector3(-0.36, 0.0, -0.36), Vector3(0.72, 1.68, 0.72)))
	var path := "res://assets/characters/sakineh_sitting.glb" if sitting else "res://assets/characters/sakineh.glb"
	var sc := _load_scene(path)
	if sc == null:
		Kit.ball(root, Vector3(0, 0.55, 0), 0.42, _cloth(Color(0.05, 0.045, 0.065)))
		return root
	var model: Node3D = sc.instantiate()
	root.add_child(model)
	_apply_sakineh_materials(model)
	# a barely perceptible sway so she never looks like a statue
	var amp := 0.007 if sitting else 0.012
	var sway := root.create_tween().set_loops()
	sway.tween_property(model, "rotation:z", amp, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(model, "rotation:z", -amp, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return root

static func _apply_sakineh_materials(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var nm := String(src.resource_name) if src != null else ""
			# surfaces in the glb: 0 = body (chador + hands), 1 = head, 2 = outer veil
			var mat: StandardMaterial3D
			var is_head := nm.findn("head") >= 0 or (nm == "" and i == 1)
			var is_veil := nm.findn("opacity") >= 0 or (nm == "" and i == 2)
			if is_head:
				mat = _tex_mat("res://assets/characters/sakineh_head.jpg", 0.52)
			elif is_veil:
				mat = _cloth(Color(0.026, 0.024, 0.030), 0.94)
			else:
				mat = _tex_mat("res://assets/characters/sakineh_body.jpg", 0.86)
			node.set_surface_override_material(i, mat)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_apply_sakineh_materials(c)

static func _wet_black() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.012, 0.014, 0.018)
	m.roughness = 0.27
	m.metallic_specular = 0.72
	m.rim_enabled = true
	m.rim = 0.75
	m.rim_tint = 0.3
	m.emission_enabled = true
	m.emission = Color(0.018, 0.036, 0.055)
	m.emission_energy_multiplier = 0.55
	return m

static func _apply_wet(node: Node, mat: Material) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for i in node.mesh.get_surface_count():
			node.set_surface_override_material(i, mat)
	for c in node.get_children():
		_apply_wet(c, mat)

# The children of the inhabitants below: tall, wet, black figures with pale
# eyes, built on the scanned "jinn" body.
static func jinn(scale_factor := 1.0, asset := "jinn") -> Node3D:
	var root := Node3D.new()
	root.set_meta("figure", asset)
	root.set_meta("bounds", AABB(Vector3(-0.32, 0.0, -0.28), Vector3(0.64, 1.72, 0.56)))
	var sc := _load_scene("res://assets/characters/%s.glb" % asset)
	if sc == null:
		Kit.ball(root, Vector3(0, 0.2, 0), 0.4, _wet_black())
		return root
	var model: Node3D = sc.instantiate()
	root.add_child(model)
	var wet := _wet_black()
	_apply_wet(model, wet)
	var skel := _find_skeleton(model)
	var eye := flat(Color(0.78, 0.93, 1.0), true)
	eye.emission_energy_multiplier = 2.6
	var head := _find_bone(skel, "Head") if skel != null else -1
	var pelvis := _find_bone(skel, "Pelvis") if skel != null else -1
	var larm := _find_bone(skel, "L UpperArm") if skel != null else -1
	var rarm := _find_bone(skel, "R UpperArm") if skel != null else -1
	if skel != null and head >= 0 and pelvis >= 0 and larm >= 0 and rarm >= 0:
		var hp := skel.get_bone_global_rest(head).origin
		var up := (hp - skel.get_bone_global_rest(pelvis).origin).normalized()
		# skeleton space: up = pelvis->head, left-right = L->R arms, face = up x lateral
		var lat := (skel.get_bone_global_rest(rarm).origin - skel.get_bone_global_rest(larm).origin).normalized()
		var fwd := up.cross(lat).normalized()
		var side := up.cross(fwd).normalized()
		# skeleton space -> model space (the avatar's root node carries the Z-up -> Y-up turn)
		var to_model: Transform3D = _rel_transform(skel, model)
		var eyes := Node3D.new()
		eyes.name = "Eyes"
		model.add_child(eyes)
		for sgn in [-1.0, 1.0]:
			var p: Vector3 = to_model * (hp + up * 0.075 + fwd * 0.105 + side * sgn * 0.034)
			Kit.mesh(eyes, _orb(0.014), p, eye)
		var mouth_mat := flat(Color(0.22, 0.01, 0.01), true)
		mouth_mat.emission_energy_multiplier = 0.9
		var mouth := Kit.mesh(eyes, _orb(0.017), to_model * (hp + up * 0.012 + fwd * 0.108), mouth_mat)
		mouth.scale = Vector3(1.5, 0.38, 0.4)
	if asset == "jinn":
		root.scale = Vector3(0.9, 1.16, 0.9) * scale_factor
	else:
		root.scale = Vector3.ONE * scale_factor
	return root

# The child of the water as it is seen: a baby in a qondāq, the swaddling cloth
# of the old village — wound tight, lying on the ground, face turned up toward
# whoever looks down at it. Local +Z is the head end.
static func swaddled_child(scale_factor := 1.0) -> Node3D:
	var root := Node3D.new()
	root.set_meta("figure", "swaddled_child")
	root.set_meta("bounds", AABB(Vector3(-0.14, 0.0, -0.30), Vector3(0.28, 0.20, 0.60)))
	var wrap := Kit.surface(Color(0.44, 0.40, 0.33), 24, 16, 0.96)
	var band := _cloth(Color(0.19, 0.15, 0.12), 0.9)
	# the bundle: an oval of cloth, head end toward +Z
	var body := SphereMesh.new()
	body.radius = 0.13
	body.height = 0.26
	body.radial_segments = 22
	body.rings = 12
	var b := Kit.mesh(root, body, Vector3(0, 0.10, -0.04), wrap)
	b.scale = Vector3(0.92, 0.80, 1.9)
	# the swaddling bands wound across the bundle
	for i in 3:
		var ring := _torus(root, Vector3(0, 0.10, 0.09 - i * 0.115), 0.085, 0.108, band)
		ring.rotation.x = PI / 2.0
		ring.scale = Vector3(1.06, 0.92, 1.0)
	# the little head at the open end, grey as the water
	var skin := _skin(Color(0.46, 0.44, 0.38))
	skin.emission_enabled = true
	skin.emission = Color(0.05, 0.055, 0.06)
	skin.emission_energy_multiplier = 0.5
	Kit.ball(root, Vector3(0, 0.105, 0.21), 0.078, skin)
	# the fold of cloth framing the face
	var hood := _torus(root, Vector3(0, 0.105, 0.176), 0.070, 0.101, wrap)
	hood.rotation.x = PI / 2.0
	hood.scale = Vector3(1.0, 0.94, 1.0)
	# eyes: two pale points that catch the light in the dark
	var eye := flat(Color(0.78, 0.93, 1.0), true)
	eye.emission_energy_multiplier = 2.4
	for sgn in [-1.0, 1.0]:
		var e := Kit.mesh(root, _orb(0.013), Vector3(sgn * 0.029, 0.112, 0.281), eye)
		e.scale = Vector3(1.0, 1.0, 0.6)
	var mouth_mat := flat(Color(0.18, 0.01, 0.01), true)
	mouth_mat.emission_energy_multiplier = 0.8
	var mouth := Kit.mesh(root, _orb(0.013), Vector3(0.0, 0.070, 0.279), mouth_mat)
	mouth.scale = Vector3(1.5, 0.5, 0.4)
	root.scale = Vector3.ONE * scale_factor
	return root

static func _orb(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s
