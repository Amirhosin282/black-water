extends Node3D
# BLACK WATER — main scene: environment, player, UI, menus, audio.

const PlayerScript = preload("res://scripts/player.gd")
const InteractableScript = preload("res://scripts/interactable.gd")
const WorldScript = preload("res://scripts/world.gd")
const AudioScript = preload("res://scripts/audio.gd")
const FONT_FA = preload("res://assets/fonts/NotoNaskhArabic-Regular.ttf")
const FONT_LATIN = preload("res://assets/fonts/NotoSans-Regular.ttf")
const SETTINGS := "user://settings.cfg"

# Night is almost black; day is a dim, dust-choked haze (the village never sees a clean sun).
const NIGHT_AMBIENT := Color(0.15, 0.18, 0.30)
const DAY_AMBIENT := Color(0.44, 0.37, 0.28)
const NIGHT_FOG := Color(0.014, 0.020, 0.040)
const DAY_FOG := Color(0.24, 0.19, 0.13)
const NIGHT_SKY_BG := Color(0.004, 0.006, 0.012)
const DAY_SKY_BG := Color(0.10, 0.085, 0.065)
const MOON_COLOR := Color(0.60, 0.55, 0.84)
const SUN_COLOR := Color(1.0, 0.70, 0.42)

const COL_TEXT := Color(0.88, 0.85, 0.78)
const COL_GOLD := Color(0.83, 0.68, 0.43)
const COL_DIM := Color(0.55, 0.54, 0.48)

var world_environment: WorldEnvironment
var player: CharacterBody3D
var ui_layer: CanvasLayer
var audio: Node
var menu_cam: Camera3D
var levels: Node3D

# HUD
var crosshair: Label
var hint_panel: PanelContainer
var hint_label: Label
var toast_label: Label
var clock: Label
var objective_tracker: VBoxContainer
var objective_title: Label
var objective_text: Label
var objective_detail: Label
var debug_label: Label

# Panels
var menu_panel: Control
var document_panel: PanelContainer
var doc_title: Label
var doc_body: Label
var doc_buttons: VBoxContainer
var doc_close: Button
var pause_panel: PanelContainer
var settings_panel: PanelContainer
var controls_panel: PanelContainer
var about_panel: PanelContainer
var notebook_panel: PanelContainer
var notebook_list: VBoxContainer
var notebook_text: Label
var notebook_empty: Label
var notebook_icon: TextureRect
var ending_panel: PanelContainer

# Settings controls
var master_slider: HSlider
var ambience_slider: HSlider
var brightness_slider: HSlider
var sensitivity_slider: HSlider
var music_slider: HSlider
var fullscreen_check: CheckButton

var is_paused := false
var in_menu := true
var document_open := false
var notebook_open := false
var ending_open := false
var choosing := false
var choice_buttons: Array = []
var previous_mouse_mode := Input.MOUSE_MODE_CAPTURED
var music_player: AudioStreamPlayer
var master_bus := 0
var ambience_bus := -1
var panel_origin := "menu"
var _ambience_level := 0
var _menu_t := 0.0
var _settings_dirty := false

# ---------------------------------------------------------------- boot

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_build_world()
	_build_player()
	levels = WorldScript.new()
	levels.main = self
	levels.player = player
	levels.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(levels)
	_build_ui()
	audio = AudioScript.new()
	audio.name = "Audio"
	add_child(audio)
	music_player = audio.music
	debug_label = _make_label("", 15, Color(0.6, 0.7, 0.6))
	debug_label.position = Vector2(20, 860)
	debug_label.hide()
	ui_layer.add_child(debug_label)
	player.camera.add_child(preload("res://scripts/flashlight.gd").new())
	world_environment.environment.background_mode = Environment.BG_SKY
	world_environment.environment.sky = preload("res://scripts/world/night.gd").new()
	_build_clock()
	_load_settings()
	# menu background: the village behind the main menu
	levels.load_level(1)
	_enter_menu()
	if Engine.is_embedded_in_editor():
		_show_toast("برای کارکرد درست ماوس، بازی را از ترمینال اجرا کن")
	if "--smoke-levels" in OS.get_cmdline_user_args():
		_smoke_levels()
	var shots_idx := OS.get_cmdline_user_args().find("--shots")
	if shots_idx >= 0 and shots_idx + 1 < OS.get_cmdline_user_args().size():
		_run_shots(OS.get_cmdline_user_args()[shots_idx + 1])
	if "--qanat-diag" in OS.get_cmdline_user_args():
		_qanat_diag(OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--qanat-diag") + 1])
	if "--overlap-audit" in OS.get_cmdline_user_args():
		_overlap_audit()
	if "--smoke-story" in OS.get_cmdline_user_args():
		_smoke_story()
	var day_idx := OS.get_cmdline_user_args().find("--shots-day")
	if day_idx >= 0 and day_idx + 1 < OS.get_cmdline_user_args().size():
		_run_day_shots(OS.get_cmdline_user_args()[day_idx + 1])
	var ui_idx := OS.get_cmdline_user_args().find("--ui-shots")
	if ui_idx >= 0 and ui_idx + 1 < OS.get_cmdline_user_args().size():
		_run_ui_shots(OS.get_cmdline_user_args()[ui_idx + 1])

func _grab(path: String) -> void:
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("UISHOT ", path)

func _run_ui_shots(dir: String) -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(dir)
	await _grab(dir + "/ui-01-menu.png")
	levels.start_new_game()
	_enter_game()
	for id in ["book1", "photo", "tape1", "key", "clue", "book2", "tape2", "confession", "echo"]:
		if id not in levels.found:
			levels.found.append(id)
		if not levels.docs.has(id):
			levels.docs[id] = [WorldScript.DOC_TITLES.get(id, id), "متن «" + WorldScript.DOC_TITLES.get(id, id) + "» اینجا نمایش داده می‌شود.\n\n«بعضی صداها، فاصله نمی‌شناسند.»"]
	levels.inventory = ["flashlight", "key", "photo", "tape1", "tape2"]
	levels.docs["tape2"] = [WorldScript.DOC_TITLES["tape2"], WorldScript.ITEM_INFO["tape2"]]
	await _grab(dir + "/ui-02-hud.png")
	_open_notebook()
	await _grab(dir + "/ui-03-notebook-docs.png")
	_set_nb_tab("items")
	await _grab(dir + "/ui-04-notebook-items.png")
	_close_notebook()
	show_document("دفترچهٔ اول رحمان", "«اگر برگشتی، به حمام نرو.\nمخصوصاً اگر صدای آب را شنیدی.»\n\n— رحمـان")
	await _grab(dir + "/ui-05-document.png")
	_close_document()
	_open_pause()
	await _grab(dir + "/ui-06-pause.png")
	_show_panel("settings", "pause")
	await _grab(dir + "/ui-07-settings.png")
	_show_panel("about", "pause")
	await _grab(dir + "/ui-08-about.png")
	_show_panel("controls", "pause")
	await _grab(dir + "/ui-09-controls.png")
	get_tree().quit()

func footstep_surface() -> String:
	if levels == null:
		return "earth"
	match levels.level:
		1: return "earth"
		2: return "stone"
		3: return "stone"
		_: return "stone"

# Dev hook: capture reference screenshots of each level and quit.
func _run_shots(dir: String) -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(dir)
	in_menu = false
	menu_panel.hide()
	menu_cam.current = false
	player.camera.current = true
	_set_hud_visible(false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for lvl in range(1, 5):
		levels.load_level(lvl)
		await get_tree().process_frame
		await get_tree().process_frame
		# the child in the hammam vanishes when the player comes close; for the
		# dev screenshots it is kept so its last view can be photographed
		if lvl == 2:
			levels.flags["hammam_child"] = true
		var spots: Array = levels.shot_spots.get(lvl, [])
		for k in spots.size():
			var from: Vector3 = spots[k][0]
			var to: Vector3 = spots[k][1]
			player.position = from
			player.velocity = Vector3.ZERO
			var d := to - from
			player.rotation.y = atan2(-d.x, -d.z)
			player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			player.camera.rotation.x = player.pitch
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var path := "%s/l%d-%02d.png" % [dir, lvl, k + 1]
			img.save_png(path)
			print("SHOT ", path)
		# the howz of Rahman's house after the water has drained away
		if lvl == 1 and spots.size() > 15:
			levels.drain_howz()
			await get_tree().create_timer(3.0).timeout
			await _shot_at(spots[15], "%s/l1-howz-dry.png" % dir)
	get_tree().quit()

func _run_day_shots(dir: String) -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(dir)
	in_menu = false
	menu_panel.hide()
	menu_cam.current = false
	player.camera.current = true
	_set_hud_visible(false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	levels.start_new_game()
	levels.minutes = 12.0 * 60.0
	levels.load_level(1)
	levels.refresh_sakineh()
	await get_tree().process_frame
	await get_tree().process_frame
	var spots: Array = levels.shot_spots_day.get(1, [])
	for k in spots.size():
		await _shot_at(spots[k], "%s/day-%02d.png" % [dir, k + 1])
	levels.found.append("sekine_mosque")
	levels.refresh_sakineh()
	await get_tree().process_frame
	spots = levels.shot_spots_home.get(1, [])
	for k in spots.size():
		await _shot_at(spots[k], "%s/home-%02d.png" % [dir, k + 1])
	# night again: she is asleep at home and her front door stays shut
	levels.minutes = 22.0 * 60.0
	levels.refresh_sakineh()
	await get_tree().process_frame
	spots = levels.shot_spots_sleep.get(1, [])
	for k in spots.size():
		await _shot_at(spots[k], "%s/sleep-%02d.png" % [dir, k + 1])
	var shut: String = levels.sakineh_door_gate()
	show_document("در خانهٔ بی‌بی سکینه", shut)
	await _grab(dir + "/sleep-02-door.png")
	_close_document()
	get_tree().quit()

func _shot_at(spot: Array, path: String) -> void:
	var from: Vector3 = spot[0]
	var to: Vector3 = spot[1]
	player.position = from
	player.velocity = Vector3.ZERO
	var d := to - from
	player.rotation.y = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.camera.rotation.x = player.pitch
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)

# ---------------------------------------------------------------- dev: overlap audit
# Walks every level and reports props, characters and interactables that sit
# inside a wall or inside one another. --overlap-audit

func _meshes_under(node: Node) -> Array:
	var res := []
	if node is MeshInstance3D and node.mesh != null:
		res.append(node)
	for c in node.get_children():
		res.append_array(_meshes_under(c))
	return res

# AABB of a node's meshes in the node's own space (before its own transform).
func _local_aabb(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv: Transform3D = node.global_transform.affine_inverse()
	for mi in _meshes_under(node):
		var t: Transform3D = inv * mi.global_transform
		var a: AABB = t * mi.get_aabb()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out

func _corners(a: AABB) -> Array:
	var c := []
	for i in 8:
		c.append(a.position + Vector3(a.size.x if i & 1 else 0.0, a.size.y if i & 2 else 0.0, a.size.z if i & 4 else 0.0))
	return c

# Separating-axis test for two oriented boxes. Returns the penetration depth
# (the smallest distance that would separate them); <= 0 means they are apart.
# A is a local AABB plus its world transform, B half extents plus its transform.
func _obb_pen(a: AABB, axf: Transform3D, b_half: Vector3, b_xf: Transform3D) -> float:
	var a_c: Vector3 = axf * a.get_center()
	var b_c: Vector3 = b_xf * Vector3.ZERO
	var ab: Basis = axf.basis.orthonormalized()
	var bb: Basis = b_xf.basis.orthonormalized()
	var asc := Vector3(axf.basis.x.length(), axf.basis.y.length(), axf.basis.z.length())
	var bsc := Vector3(b_xf.basis.x.length(), b_xf.basis.y.length(), b_xf.basis.z.length())
	var ah := a.size * 0.5 * asc
	var bh := b_half * bsc
	var A := [ab.x, ab.y, ab.z]
	var B := [bb.x, bb.y, bb.z]
	var t: Vector3 = b_c - a_c
	var axes := []
	for i in 3:
		axes.append(A[i])
		axes.append(B[i])
	for i in 3:
		for j in 3:
			var c: Vector3 = A[i].cross(B[j])
			if c.length() > 1e-4:
				axes.append(c.normalized())
	var best := INF
	for L in axes:
		var ra := 0.0
		var rb := 0.0
		for i in 3:
			ra += ah[i] * absf(A[i].dot(L))
			rb += bh[i] * absf(B[i].dot(L))
		var pen: float = ra + rb - absf(t.dot(L))
		if pen <= 0.0:
			return -1.0
		if pen < best:
			best = pen
	return best

func _collect_solids(node: Node, out: Array, skipped: Array) -> void:
	if node is Interactable:
		pass
	elif node is StaticBody3D:
		for c in node.get_children():
			if c is CollisionShape3D and c.shape != null:
				var sh: Shape3D = c.shape
				var half := Vector3.ZERO
				var ok := true
				if sh is BoxShape3D:
					half = sh.size * 0.5
				elif sh is CylinderShape3D:
					half = Vector3(sh.radius, sh.height * 0.5, sh.radius)
				elif sh is SphereShape3D:
					half = Vector3(sh.radius, sh.radius, sh.radius)
				else:
					ok = false
				if ok:
					out.append({"half": half, "xf": c.global_transform, "node": node})
				else:
					skipped.append(node.name)
	for c in node.get_children():
		_collect_solids(c, out, skipped)

func _item_entry(node: Node3D, label: String, kind: String) -> Dictionary:
	var a: AABB = _local_aabb(node)
	if node.has_meta("bounds"):
		a = node.get_meta("bounds")
	return {"aabb": a, "xf": node.global_transform, "name": label, "kind": kind, "node": node}

func _audit_level(index: int) -> int:
	var world: Node3D = levels.world
	var solids := []
	var skipped := []
	_collect_solids(world, solids, skipped)
	var props := []
	var figures := []
	var inter := []
	var stack := [world]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n.has_meta("prop"):
			props.append(_item_entry(n, String(n.get_meta("prop")), "prop"))
		elif n.has_meta("figure"):
			figures.append(_item_entry(n, String(n.get_meta("figure")), "figure"))
		elif n is Interactable:
			inter.append(_item_entry(n, "interactable", "interactable"))
		for c in n.get_children():
			stack.append(c)
	var issues := 0
	var T := 0.07
	for f in figures:
		print("AUDIT L%d figure %s visible=%s at %s euler %s bounds %s..%s" % [index, f.name, str(f.node.visible), _v(f.xf.origin), _v(f.xf.basis.get_euler() * 57.2958), _v(f.aabb.position), _v(f.aabb.end)])
	for p in props:
		for s in solids:
			var d := _obb_pen(p.aabb, p.xf, s.half, s.xf)
			if d > T:
				issues += 1
				print("AUDIT L%d prop %s inside solid at %s depth %.2f (solid %s at %s half %s euler %s prop half %s prop euler %s)" % [index, p.name, _v(p.xf.origin), d, s.node.name, _v(s.xf.origin), _v(s.half), _v(s.xf.basis.get_euler() * 57.2958), _v(p.aabb.size * 0.5), _v(p.xf.basis.get_euler() * 57.2958)])
	for i in props.size():
		for j in range(i + 1, props.size()):
			var pb: Dictionary = props[j]
			var d := _obb_pen(props[i].aabb, props[i].xf, pb.aabb.size * 0.5, pb.xf * Transform3D(Basis(), pb.aabb.get_center()))
			if d > T:
				issues += 1
				print("AUDIT L%d prop %s overlaps prop %s at %s depth %.2f" % [index, props[i].name, pb.name, _v(props[i].xf.origin), d])
	for f in figures:
		for s in solids:
			var d := _obb_pen(f.aabb, f.xf, s.half, s.xf)
			if d > 0.04:
				issues += 1
				print("AUDIT L%d figure %s inside solid at %s depth %.2f (solid %s at %s half %s)" % [index, f.name, _v(f.xf.origin), d, s.node.name, _v(s.xf.origin), _v(s.half)])
		for p in props:
			var d := _obb_pen(f.aabb, f.xf, p.aabb.size * 0.5, p.xf * Transform3D(Basis(), p.aabb.get_center()))
			if d > 0.04:
				issues += 1
				print("AUDIT L%d figure %s overlaps prop %s at %s depth %.2f (prop at %s)" % [index, f.name, p.name, _v(f.xf.origin), d, _v(p.xf.origin)])
	var id_of := {}
	for id in levels.items:
		id_of[levels.items[id]] = id
	for it in inter:
		var c: Vector3 = it.xf * it.aabb.get_center()
		var nm: String = str(id_of.get(it.node, "?"))
		for s in solids:
			var loc: Vector3 = s.xf.affine_inverse() * c
			if absf(loc.x) < s.half.x - 0.02 and absf(loc.y) < s.half.y - 0.02 and absf(loc.z) < s.half.z - 0.02:
				issues += 1
				print("AUDIT L%d interactable %s center inside solid at %s (solid %s at %s half %s)" % [index, nm, _v(c), s.node.name, _v(s.xf.origin), _v(s.half)])
				break
	# the player spawn point must stand in open air
	var pp: Vector3 = player.position + Vector3(0, 0.9, 0)
	for s in solids:
		var loc: Vector3 = s.xf.affine_inverse() * pp
		if absf(loc.x) < s.half.x - 0.05 and absf(loc.y) < s.half.y - 0.05 and absf(loc.z) < s.half.z - 0.05:
			issues += 1
			print("AUDIT L%d player spawn inside solid at %s (solid %s at %s half %s)" % [index, _v(player.position), s.node.name, _v(s.xf.origin), _v(s.half)])
			break
	# level 3's corridor is a swept trimesh, so it is checked against its
	# centreline instead: every prop must sit inside the 1.7 m half-width
	if index == 3:
		var qanat_pts: Array = load("res://scripts/world/qanat.gd").POINTS
		var half_w: float = load("res://scripts/world/qanat.gd").HALF_W
		for item in props:
			var c: Vector3 = item.xf.origin
			var off := 1e9
			for i in qanat_pts.size() - 1:
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), qanat_pts[i], qanat_pts[i + 1])
				off = minf(off, q.distance_to(Vector2(c.x, c.z)))
			var r: float = Vector2(item.aabb.size.x, item.aabb.size.z).length() * 0.5
			if off + r > half_w:
				issues += 1
				print("AUDIT L3 prop %s at %s sits %.2f m off the tunnel centreline (half width %.2f, radius %.2f)" % [item.name, _v(c), off, half_w, r])
		for item in inter:
			var c2: Vector3 = item.xf.origin
			var off2 := 1e9
			for i in qanat_pts.size() - 1:
				var q2: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(c2.x, c2.z), qanat_pts[i], qanat_pts[i + 1])
				off2 = minf(off2, q2.distance_to(Vector2(c2.x, c2.z)))
			if off2 > half_w + 0.12:
				issues += 1
				print("AUDIT L3 interactable %s at %s sits %.2f m off the tunnel centreline" % [str(id_of.get(item.node, "?")), _v(c2), off2])
	print("AUDIT L%d props=%d figures=%d interactables=%d solids=%d skipped_shapes=%d issues=%d" % [index, props.size(), figures.size(), inter.size(), solids.size(), skipped.size(), issues])
	return issues

func _v(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]

func _overlap_audit() -> void:
	await get_tree().process_frame
	var total := 0
	for i in range(1, 5):
		levels.load_level(i)
		await get_tree().process_frame
		await get_tree().process_frame
		total += _audit_level(i)
		if i == 1:
			# also audit the daytime and the sleeping states of the village
			levels.minutes = 12.0 * 60.0
			levels.found.append("sekine_mosque")
			levels.refresh_sakineh()
			await get_tree().process_frame
			print("AUDIT L1 daytime:")
			total += _audit_level(1)
			levels.minutes = 22.0 * 60.0
			levels.refresh_sakineh()
			await get_tree().process_frame
			print("AUDIT L1 asleep:")
			total += _audit_level(1)
	print("AUDIT total issues=", total)
	get_tree().quit()

# Dev: walk the qanat with bright ambient light so its geometry can be inspected.
const QPTS := [Vector2(0, 8), Vector2(0, -4), Vector2(4.5, -16), Vector2(-3.0, -28), Vector2(2.5, -42), Vector2(0, -56)]

func _q_at(z: float) -> Vector2:
	for i in QPTS.size() - 1:
		var a: Vector2 = QPTS[i]
		var b: Vector2 = QPTS[i + 1]
		if z <= a.y and z >= b.y:
			return a.lerp(b, (z - a.y) / (b.y - a.y))
	return Vector2(0.0, z)

func _qanat_diag(dir: String) -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(dir)
	in_menu = false
	menu_panel.hide()
	menu_cam.current = false
	player.camera.current = true
	_set_hud_visible(false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	levels.load_level(3)
	await get_tree().process_frame
	await get_tree().process_frame
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.9, 0.92, 1.0)
	lamp.light_energy = 6.0
	lamp.omni_range = 26.0
	lamp.position = Vector3(0.0, 0.4, 0.0)
	player.camera.add_child(lamp)
	var zs := [6.0, 2.0, -2.0, -6.0, -10.0, -14.0, -18.0, -22.0, -26.0, -30.0, -34.0, -38.0, -42.0, -46.0, -50.0, -53.0]
	for k in zs.size():
		var z: float = zs[k]
		var c := _q_at(z)
		var c2 := _q_at(z - 4.0)
		player.position = Vector3(c.x, 1.35, z)
		player.velocity = Vector3.ZERO
		var d := Vector3(c2.x - c.x, 0.05, c2.y - z)
		player.rotation.y = atan2(-d.x, -d.z)
		player.pitch = 0.0
		player.camera.rotation.x = 0.0
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/q-%02d.png" % [dir, k + 1])
	# bird's-eye view of the whole tunnel with the debug material
	player.position = Vector3(0.5, 34.0, -24.0)
	player.rotation.y = 0.0
	player.pitch = -1.45
	player.camera.rotation.x = -1.45
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/top.png" % dir)
	print("QDIAG done")
	get_tree().quit()

func _smoke_levels() -> void:
	await get_tree().process_frame
	for i in range(1, 5):
		levels.load_level(i)
		await get_tree().process_frame
		await get_tree().process_frame
		print("SMOKE level ", i, " ok, nodes=", levels.world.get_child_count(), " player=", player.position)
	print("SMOKE done")
	get_tree().quit()

func _enter_menu() -> void:
	in_menu = true
	is_paused = false
	document_open = false
	notebook_open = false
	ending_open = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_panel.show()
	pause_panel.hide()
	settings_panel.hide()
	controls_panel.hide()
	about_panel.hide()
	notebook_panel.hide()
	document_panel.hide()
	ending_panel.hide()
	_set_hud_visible(false)
	menu_cam.current = true
	if audio:
		audio.stop_music(0.4)
		audio.start_music("music/menu_theme.ogg", -9.0, 1.5)

func _enter_game() -> void:
	in_menu = false
	is_paused = false
	menu_panel.hide()
	get_tree().paused = false
	player.camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_hud_visible(true)
	if audio:
		audio.stop_music(0.6)

func _start_new_game() -> void:
	levels.start_new_game()
	_enter_game()
	_show_toast(WorldScript.TITLES[levels.level])

func _continue_game() -> void:
	if levels.load_game():
		_enter_game()
		_show_toast(WorldScript.TITLES[levels.level])
	else:
		_enter_menu()

func _set_hud_visible(v: bool) -> void:
	crosshair.visible = v
	if objective_tracker:
		objective_tracker.visible = v
	if clock:
		clock.visible = v
	if not v:
		hint_panel.visible = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		_set_fullscreen(not _is_fullscreen())
		get_viewport().set_input_as_handled()

func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if fullscreen_check:
		fullscreen_check.set_pressed_no_signal(on)
	_save_settings()

# ---------------------------------------------------------------- per-frame

func _process(delta: float) -> void:
	_menu_t += delta
	if menu_cam and in_menu:
		menu_cam.position = Vector3(sin(_menu_t * 0.045) * 3.2, 5.2 + sin(_menu_t * 0.07) * 0.25, 27.5)
		menu_cam.look_at(Vector3(sin(_menu_t * 0.03) * 1.2, 2.2, -6.0))
	if levels:
		var t := int(levels.minutes)
		clock.text = "%02d:%02d" % [t / 60, t % 60]
		clock.visible = not is_paused and not in_menu and not document_open and not notebook_open
		_apply_time_of_day()
	if objective_tracker:
		objective_tracker.visible = not is_paused and not in_menu and not document_open and not notebook_open and not ending_open
	if debug_label and debug_label.visible:
		debug_label.text = "v2.0 | mode=%d motions=%d driver=%s embedded=%s" % [Input.mouse_mode, player.motions, DisplayServer.get_name(), Engine.is_embedded_in_editor()]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		debug_label.visible = not debug_label.visible
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if in_menu or ending_open:
			return
		if document_open:
			return
		if notebook_open:
			_close_notebook()
		else:
			_open_notebook()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if ending_open:
			return
		if document_open:
			if not choosing:
				_close_document()
			get_viewport().set_input_as_handled()
			return
		if in_menu:
			if settings_panel.visible or controls_panel.visible or about_panel.visible:
				_show_panel("menu")
			return
		if notebook_open:
			_close_notebook()
			get_viewport().set_input_as_handled()
			return
		if is_paused:
			if settings_panel.visible or controls_panel.visible or about_panel.visible:
				_show_panel("pause")
			else:
				_resume_game()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if choosing:
		return
	if event.is_action_pressed("interact") and document_open:
		_close_document()
		return
	if event.is_action_pressed("interact") and notebook_open:
		_close_notebook()

# ---------------------------------------------------------------- environment / player

func _ensure_audio_buses() -> void:
	master_bus = AudioServer.get_bus_index("Master")
	for bus_name in ["Ambience", "Music"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	ambience_bus = AudioServer.get_bus_index("Ambience")

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = NIGHT_SKY_BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = NIGHT_AMBIENT
	env.ambient_light_energy = 0.14
	env.fog_enabled = true
	env.fog_light_color = NIGHT_FOG
	env.fog_density = 0.032
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	world_environment.environment = env
	add_child(world_environment)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.position = Vector3(0, 0.98, 4.4)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.82
	collision.shape = capsule
	player.add_child(collision)
	# menu camera: a slow pan over the village behind the main menu
	menu_cam = Camera3D.new()
	menu_cam.name = "MenuCamera"
	menu_cam.fov = 62.0
	menu_cam.position = Vector3(0, 5.2, 27.5)
	add_child(menu_cam)
	menu_cam.current = true

func _build_clock() -> void:
	clock = Label.new()
	clock.layout_direction = Control.LAYOUT_DIRECTION_LTR
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_font_override("font", FONT_LATIN)
	clock.add_theme_font_size_override("font_size", 34)
	clock.add_theme_color_override("font_color", Color(0.25, 1.0, 0.4))
	clock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock.offset_left = -190
	clock.offset_right = -42
	clock.offset_top = 190
	clock.offset_bottom = 240
	ui_layer.add_child(clock)

# 0 at night, 1 in the dusty daylight hours (about 06:30 to 18:30).
# Only the open village (level 1) sees the sky; the interiors stay in the dark.
func _day_factor() -> float:
	if levels == null or levels.level != 1:
		return 0.0
	var h: float = levels.minutes / 60.0
	var dawn := smoothstep(5.2, 7.4, h)
	var dusk := 1.0 - smoothstep(17.6, 19.8, h)
	return dawn * dusk

func _apply_time_of_day() -> void:
	var env := world_environment.environment
	if env == null or env.sky == null:
		return
	var day := _day_factor()
	if in_menu:
		day = 0.0
	env.ambient_light_color = NIGHT_AMBIENT.lerp(DAY_AMBIENT, day)
	env.ambient_light_energy = lerpf(0.13, 0.30, day)
	env.fog_light_color = NIGHT_FOG.lerp(DAY_FOG, day)
	env.fog_density = lerpf(0.032, 0.027, day)
	env.background_color = NIGHT_SKY_BG.lerp(DAY_SKY_BG, day)
	env.sky.sky_material.set_shader_parameter("day", day)
	if levels.sun != null and is_instance_valid(levels.sun):
		levels.sun.light_color = MOON_COLOR.lerp(SUN_COLOR, day)
		levels.sun.light_energy = lerpf(0.34, 0.52, day) + (0.12 if in_menu else 0.0)
		levels.sun.rotation_degrees = Vector3(-46.0, 38.0, 0.0).lerp(Vector3(-58.0, 26.0, 0.0), day)

# ---------------------------------------------------------------- UI helpers

func _font_theme(control: Control, size: int = 20, color: Color = COL_TEXT) -> void:
	control.add_theme_font_override("font", FONT_FA)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)

func _style_panel(panel: PanelContainer, fill: Color = Color(0.035, 0.043, 0.045, 0.97), border: Color = Color(0.48, 0.37, 0.22, 0.8)) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)

func _make_label(text_value: String, size: int = 20, color: Color = COL_TEXT) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_font_theme(label, size, color)
	label.layout_direction = Control.LAYOUT_DIRECTION_RTL
	return label

func _make_button(caption: String, callback: Callable, size := 280) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(size, 48)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", FONT_FA)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color(0.91, 0.87, 0.77))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.68))
	b.add_theme_color_override("font_pressed_color", Color(0.75, 0.65, 0.45))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.095, 0.087, 0.88)
	normal.border_color = Color(0.28, 0.24, 0.17, 0.8)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.15, 0.115, 1)
	hover.border_color = Color(0.65, 0.49, 0.25, 1)
	var pressed := hover.duplicate()
	pressed.bg_color = Color(0.22, 0.2, 0.14, 1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.pressed.connect(callback)
	b.mouse_entered.connect(func(): if audio: audio.ui("hover"))
	return b

func _center_panel(panel: Control, width: float, height: float) -> void:
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -width / 2.0
	panel.offset_right = width / 2.0
	panel.offset_top = -height / 2.0
	panel.offset_bottom = height / 2.0

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	add_to_group("game_ui")

	crosshair = Label.new()
	crosshair.text = "·"
	crosshair.add_theme_font_override("font", FONT_LATIN)
	crosshair.add_theme_font_size_override("font_size", 34)
	crosshair.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68, 0.85))
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -6
	crosshair.offset_top = -17
	crosshair.offset_right = 6
	crosshair.offset_bottom = 17
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_layer.add_child(crosshair)

	hint_panel = PanelContainer.new()
	_style_panel(hint_panel, Color(0.025, 0.03, 0.03, 0.88), Color(0.48, 0.37, 0.22, 0.55))
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = -200
	hint_panel.offset_right = 200
	hint_panel.offset_top = -96
	hint_panel.offset_bottom = -44
	hint_panel.visible = false
	ui_layer.add_child(hint_panel)
	hint_label = _make_label("", 18, Color(0.93, 0.88, 0.75))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_panel.add_child(hint_label)

	toast_label = _make_label("", 19, Color(0.9, 0.84, 0.7))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.anchor_left = 0.2
	toast_label.anchor_right = 0.8
	toast_label.anchor_top = 0.0
	toast_label.anchor_bottom = 0.0
	toast_label.offset_top = 90
	toast_label.offset_bottom = 132
	toast_label.add_theme_color_override("font_outline_color", Color(0.01, 0.012, 0.015, 0.9))
	toast_label.add_theme_constant_override("outline_size", 5)
	ui_layer.add_child(toast_label)

	_build_objective_tracker()
	_build_document_panel()
	_build_notebook_panel()
	_build_menu_panel()
	_build_pause_panel()
	_build_settings_panel()
	_build_controls_panel()
	_build_about_panel()
	_build_ending_panel()

func _build_objective_tracker() -> void:
	# Text-only objective tracker: no panel, card, border, or filled background.
	objective_tracker = VBoxContainer.new()
	objective_tracker.name = "ObjectiveTracker"
	objective_tracker.anchor_left = 1.0
	objective_tracker.anchor_right = 1.0
	objective_tracker.anchor_top = 0.0
	objective_tracker.anchor_bottom = 0.0
	objective_tracker.offset_left = -470
	objective_tracker.offset_right = -42
	objective_tracker.offset_top = 42
	objective_tracker.offset_bottom = 176
	objective_tracker.add_theme_constant_override("separation", 7)
	objective_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_tracker.layout_direction = Control.LAYOUT_DIRECTION_LTR
	ui_layer.add_child(objective_tracker)

	objective_title = _make_label("هدف فعلی", 15, Color(0.78, 0.68, 0.49, 0.96))
	objective_title.add_theme_color_override("font_outline_color", Color(0.015, 0.018, 0.02, 0.92))
	objective_title.add_theme_constant_override("outline_size", 4)
	objective_tracker.add_child(objective_title)

	objective_text = _make_label("خانهٔ پدربزرگ را پیدا کن", 23, Color(0.96, 0.92, 0.82))
	objective_text.add_theme_color_override("font_outline_color", Color(0.015, 0.018, 0.02, 0.96))
	objective_text.add_theme_constant_override("outline_size", 5)
	objective_tracker.add_child(objective_text)

	objective_detail = _make_label("در کوچه‌های سرابان به دنبال خانهٔ قدیمی رحمان بگرد.", 15, Color(0.82, 0.81, 0.75, 0.96))
	objective_detail.add_theme_color_override("font_outline_color", Color(0.015, 0.018, 0.02, 0.96))
	objective_detail.add_theme_constant_override("outline_size", 4)
	objective_tracker.add_child(objective_detail)

func update_objective(index: int) -> void:
	if not is_instance_valid(objective_text):
		return
	var data: Array = WorldScript.OBJECTIVES[clampi(index, 0, WorldScript.OBJECTIVES.size() - 1)]
	var changed: bool = objective_text.text != data[0]
	objective_title.text = "هدف فعلی"
	objective_text.text = data[0]
	objective_detail.text = data[1]
	objective_text.modulate.a = 1.0
	objective_detail.modulate.a = 1.0
	if changed and not in_menu and audio:
		audio.ui("open")

# ---------------------------------------------------------------- documents / choices

func _build_document_panel() -> void:
	document_panel = PanelContainer.new()
	_style_panel(document_panel, Color(0.035, 0.031, 0.026, 0.985), Color(0.55, 0.42, 0.25, 0.9))
	_center_panel(document_panel, 760, 520)
	document_panel.visible = false
	ui_layer.add_child(document_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	document_panel.add_child(col)
	doc_title = _make_label("یادداشت", 27, COL_GOLD)
	col.add_child(doc_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 250)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	doc_body = _make_label("", 22, COL_TEXT)
	doc_body.name = "DocumentBody"
	doc_body.custom_minimum_size = Vector2(650, 240)
	doc_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doc_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scroll.add_child(doc_body)
	doc_buttons = VBoxContainer.new()
	doc_buttons.add_theme_constant_override("separation", 10)
	doc_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(doc_buttons)
	doc_close = _make_button("بستن  ·  E", func(): _close_document(), 680)
	doc_close.custom_minimum_size = Vector2(680, 46)
	col.add_child(doc_close)

func show_document(title_text: String, body_text: String) -> void:
	choosing = false
	doc_title.text = title_text
	doc_body.text = body_text
	for b in choice_buttons:
		if is_instance_valid(b):
			b.queue_free()
	choice_buttons.clear()
	doc_close.show()
	document_panel.show()
	document_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if audio:
		audio.ui("open")

func show_choice(_title_text: String, text: String, options: Array) -> void:
	show_document(_title_text, text)
	choosing = true
	doc_close.hide()
	for option in options:
		var idx := choice_buttons.size()
		var btn := _make_button(option[0], func(): _choose(idx, options), 680)
		btn.custom_minimum_size = Vector2(680, 46)
		doc_buttons.add_child(btn)
		choice_buttons.append(btn)

func _choose(idx: int, options: Array) -> void:
	var callback: Callable = options[idx][1]
	_close_document()
	callback.call()

func _close_document() -> void:
	choosing = false
	for b in choice_buttons:
		if is_instance_valid(b):
			b.queue_free()
	choice_buttons.clear()
	doc_close.show()
	document_panel.hide()
	document_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false
	is_paused = false

# ---------------------------------------------------------------- ending

func _build_ending_panel() -> void:
	ending_panel = PanelContainer.new()
	_style_panel(ending_panel, Color(0.015, 0.018, 0.022, 0.985), Color(0.55, 0.42, 0.25, 0.9))
	_center_panel(ending_panel, 760, 500)
	ending_panel.visible = false
	ui_layer.add_child(ending_panel)

func show_ending(title: String, text: String) -> void:
	if ending_open:
		return
	ending_open = true
	document_open = false
	choosing = false
	document_panel.hide()
	for c in ending_panel.get_children():
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	ending_panel.add_child(col)
	var t := _make_label("پایان  ·  " + title, 34, COL_GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var b := _make_label(text, 21, COL_TEXT)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(640, 180)
	col.add_child(b)
	var author := _make_label("ساخته‌ی امیرحسین اسدپور", 15, COL_DIM)
	author.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(author)
	var back := _make_button("بازگشت به منوی اصلی", func(): _back_to_menu_from_ending(), 400)
	col.add_child(back)
	col.add_child(_make_button("خروج", func(): get_tree().quit(), 400))
	ending_panel.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_hud_visible(false)

func _back_to_menu_from_ending() -> void:
	ending_open = false
	ending_panel.hide()
	in_menu = true
	levels.ending = ""
	levels.clear_save()
	levels.load_level(1)
	_enter_menu()

# ---------------------------------------------------------------- notebook

func _build_notebook_panel() -> void:
	notebook_panel = PanelContainer.new()
	_style_panel(notebook_panel, Color(0.03, 0.03, 0.032, 0.985), Color(0.5, 0.39, 0.23, 0.9))
	_center_panel(notebook_panel, 980, 640)
	notebook_panel.visible = false
	ui_layer.add_child(notebook_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	notebook_panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var title := _make_label("دفترچهٔ یونس", 29, COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var hint := _make_label("Tab / Esc — بستن", 14, COL_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.custom_minimum_size = Vector2(150, 0)
	head.add_child(hint)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	nb_tab_docs = _make_button("یادداشت‌ها", func(): _set_nb_tab("docs"), 220)
	nb_tab_docs.custom_minimum_size = Vector2(220, 40)
	nb_tab_docs.add_theme_font_size_override("font_size", 18)
	tabs.add_child(nb_tab_docs)
	nb_tab_items = _make_button("کوله‌پشتی", func(): _set_nb_tab("items"), 220)
	nb_tab_items.custom_minimum_size = Vector2(220, 40)
	nb_tab_items.add_theme_font_size_override("font_size", 18)
	tabs.add_child(nb_tab_items)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(330, 500)
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var list_title := _make_label("فهرست", 16, COL_DIM)
	left.add_child(list_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 460)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	notebook_list = VBoxContainer.new()
	notebook_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notebook_list.add_theme_constant_override("separation", 6)
	scroll.add_child(notebook_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	notebook_icon = TextureRect.new()
	notebook_icon.custom_minimum_size = Vector2(96, 96)
	notebook_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	notebook_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notebook_icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(notebook_icon)
	notebook_empty = _make_label("هنوز چیزی پیدا نکرده‌ای.", 18, COL_DIM)
	notebook_empty.custom_minimum_size = Vector2(520, 460)
	right.add_child(notebook_empty)
	notebook_text = _make_label("", 20, COL_TEXT)
	notebook_text.custom_minimum_size = Vector2(520, 460)
	notebook_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notebook_text.visible = false
	right.add_child(notebook_text)

func _open_notebook(from_pause := false) -> void:
	if in_menu or ending_open:
		return
	notebook_open = true
	is_paused = true
	_pause_origin = "notebook_pause" if from_pause else "notebook"
	document_panel.hide()
	_notebook_rebuild()
	notebook_panel.show()
	pause_panel.hide()
	settings_panel.hide()
	controls_panel.hide()
	about_panel.hide()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if audio:
		audio.ui("open")

func _close_notebook() -> void:
	notebook_open = false
	notebook_panel.hide()
	if _pause_origin == "notebook_pause":
		notebook_open = false
		get_tree().paused = true
		pause_panel.show()
		_pause_origin = "pause"
		return
	get_tree().paused = false
	is_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

var _pause_origin := "notebook"

var _nb_tab := "docs"
var nb_tab_docs: Button
var nb_tab_items: Button

func _set_nb_tab(tab: String) -> void:
	_nb_tab = tab
	_notebook_rebuild()
	if audio:
		audio.ui("click")

func _icon_for(id: String) -> Texture2D:
	for path in ["res://assets/ui/icons/%s.png" % id, "res://assets/ui/icons/doc.png"]:
		if ResourceLoader.exists(path):
			return load(path)
	return null

func _show_in_notebook(id: String, body: String) -> void:
	notebook_text.text = body
	notebook_text.visible = true
	if notebook_icon:
		notebook_icon.texture = _icon_for(id)

func _notebook_rebuild() -> void:
	for c in notebook_list.get_children():
		c.queue_free()
	var ids: Array = []
	if _nb_tab == "items":
		ids = levels.inventory.duplicate()
		ids.reverse()
	else:
		for id in levels.found:
			if levels.docs.has(id) and id not in levels.inventory:
				ids.append(id)
		ids.reverse()
	var any: bool = ids.size() > 0
	notebook_empty.visible = not any
	notebook_text.visible = any
	if nb_tab_docs:
		nb_tab_docs.modulate = Color(1, 1, 1) if _nb_tab == "docs" else Color(0.62, 0.6, 0.56)
		nb_tab_items.modulate = Color(1, 1, 1) if _nb_tab == "items" else Color(0.62, 0.6, 0.56)
	if not any:
		notebook_text.text = ""
		if notebook_icon:
			notebook_icon.texture = null
		notebook_empty.text = "هنوز چیزی پیدا نکرده‌ای." if _nb_tab == "docs" else "کوله‌پشتی خالی است."
		return
	var first_id := ""
	var first_text := ""
	var first := true
	for id in ids:
		var title: String = levels.docs[id][0] if levels.docs.has(id) else WorldScript.DOC_TITLES.get(id, str(id))
		var body: String = ""
		if levels.docs.has(id):
			body = levels.docs[id][1]
		elif WorldScript.ITEM_INFO.has(id):
			body = WorldScript.ITEM_INFO[id]
		var btn := _make_button(title, _show_in_notebook.bind(id, body), 320)
		btn.custom_minimum_size = Vector2(320, 52)
		btn.add_theme_font_size_override("font_size", 17)
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var tex := _icon_for(id)
		if tex:
			btn.icon = tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 38)
		notebook_list.add_child(btn)
		if first:
			first_id = id
			first_text = body
			first = false
	_show_in_notebook(first_id, first_text)

# ---------------------------------------------------------------- main menu

func _build_menu_panel() -> void:
	menu_panel = Control.new()
	menu_panel.name = "MainMenu"
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(menu_panel)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.01, 0.015, 0.42)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_panel.add_child(shade)

	var title_box := VBoxContainer.new()
	title_box.anchor_left = 0.5
	title_box.anchor_right = 0.5
	title_box.anchor_top = 0.0
	title_box.anchor_bottom = 0.0
	title_box.offset_left = -320
	title_box.offset_right = 320
	title_box.offset_top = 118
	title_box.offset_bottom = 330
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 4)
	menu_panel.add_child(title_box)

	var big := _make_label("آب سیاه", 88, Color(0.87, 0.72, 0.45))
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_color_override("font_outline_color", Color(0.01, 0.012, 0.015, 0.85))
	big.add_theme_constant_override("outline_size", 8)
	title_box.add_child(big)

	var latin := _make_label("B L A C K   W A T E R", 22, Color(0.62, 0.58, 0.47))
	latin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	latin.add_theme_font_override("font", FONT_LATIN)
	title_box.add_child(latin)

	var tag := _make_label("بازگشت به سرابان", 18, Color(0.6, 0.56, 0.48))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(tag)

	var buttons := VBoxContainer.new()
	buttons.anchor_left = 0.5
	buttons.anchor_right = 0.5
	buttons.anchor_top = 0.5
	buttons.anchor_bottom = 0.5
	buttons.offset_left = -170
	buttons.offset_right = 170
	buttons.offset_top = -40
	buttons.offset_bottom = 320
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu_panel.add_child(buttons)

	var new_btn := _make_button("شروع تازه", func():
		if levels.has_save():
			levels.clear_save()
		_start_new_game(), 340)
	buttons.add_child(new_btn)
	if levels.has_save():
		buttons.add_child(_make_button("ادامه", func(): _continue_game(), 340))
	buttons.add_child(_make_button("تنظیمات", func(): _show_panel("settings", "menu"), 340))
	buttons.add_child(_make_button("راهنمای کنترل‌ها", func(): _show_panel("controls", "menu"), 340))
	buttons.add_child(_make_button("دربارهٔ بازی", func(): _show_panel("about", "menu"), 340))
	buttons.add_child(_make_button("خروج", func(): get_tree().quit(), 340))

	var ver := _make_label("نسخهٔ ۲٫۰  —  ساخته‌ی امیرحسین اسدپور", 14, Color(0.45, 0.43, 0.38))
	ver.anchor_left = 0.0
	ver.anchor_right = 0.0
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 30
	ver.offset_top = -44
	ver.offset_right = 400
	ver.offset_bottom = -16
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	menu_panel.add_child(ver)

# ---------------------------------------------------------------- pause / settings / controls / about

func _build_pause_panel() -> void:
	pause_panel = PanelContainer.new()
	_style_panel(pause_panel, Color(0.025, 0.032, 0.034, 0.985), Color(0.52, 0.39, 0.23, 0.95))
	_center_panel(pause_panel, 520, 640)
	pause_panel.visible = false
	ui_layer.add_child(pause_panel)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	pause_panel.add_child(col)
	var title := _make_label("آب سیاه", 38, Color(0.82, 0.68, 0.44))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var subtitle := _make_label("BLACK WATER   /   مکث", 13, Color(0.52, 0.53, 0.49))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)
	col.add_child(_make_button("ادامهٔ بازی", _resume_game))
	col.add_child(_make_button("دفترچهٔ یونس", func(): _open_notebook(true)))
	col.add_child(_make_button("تنظیمات", func(): _show_panel("settings", "pause")))
	col.add_child(_make_button("کنترل‌ها", func(): _show_panel("controls", "pause")))
	col.add_child(_make_button("دربارهٔ بازی", func(): _show_panel("about", "pause")))
	col.add_child(_make_button("خروج از بازی", func(): get_tree().quit()))
	var footer := _make_label("برای بازگشت به بازی، Esc را بزنید", 15, Color(0.55, 0.54, 0.48))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(footer)

func _subpanel(title_text: String, height: float) -> PanelContainer:
	var panel := PanelContainer.new()
	_style_panel(panel)
	_center_panel(panel, 660, height)
	panel.visible = false
	ui_layer.add_child(panel)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var tl := _make_label(title_text, 29, COL_GOLD)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tl)
	return panel

func _build_settings_panel() -> void:
	settings_panel = _subpanel("تنظیمات", 800)
	var col := settings_panel.get_child(0) as VBoxContainer

	col.add_child(_make_label("روشنایی تصویر", 18))
	brightness_slider = HSlider.new()
	brightness_slider.min_value = 0.65
	brightness_slider.max_value = 1.35
	brightness_slider.step = 0.01
	brightness_slider.value = 1.0
	brightness_slider.value_changed.connect(_on_brightness_changed)
	col.add_child(brightness_slider)

	col.add_child(_make_label("صدای کلی", 18))
	master_slider = HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 1.0
	master_slider.step = 0.01
	master_slider.value = 1.0
	master_slider.value_changed.connect(_on_master_changed)
	col.add_child(master_slider)

	col.add_child(_make_label("صدای محیط", 18))
	ambience_slider = HSlider.new()
	ambience_slider.min_value = 0.0
	ambience_slider.max_value = 1.0
	ambience_slider.step = 0.01
	ambience_slider.value = 0.85
	ambience_slider.value_changed.connect(_on_ambience_changed)
	col.add_child(ambience_slider)

	col.add_child(_make_label("صدای موسیقی", 18))
	music_slider = HSlider.new()
	music_slider.max_value = 1.0
	music_slider.step = 0.01
	music_slider.value = 0.7
	music_slider.value_changed.connect(_on_music_changed)
	col.add_child(music_slider)

	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "تمام‌صفحه  (F12)"
	fullscreen_check.add_theme_font_override("font", FONT_FA)
	fullscreen_check.toggled.connect(_set_fullscreen)
	col.add_child(fullscreen_check)

	col.add_child(_make_label("حساسیت ماوس", 18))
	sensitivity_slider = HSlider.new()
	sensitivity_slider.min_value = 0.0007
	sensitivity_slider.max_value = 0.0045
	sensitivity_slider.step = 0.0001
	sensitivity_slider.value = 0.0018
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	col.add_child(sensitivity_slider)

	col.add_child(_make_button("بازگشت", func(): _show_panel("back")))

func _control_card(action: String, key: String) -> PanelContainer:
	var card := PanelContainer.new()
	_style_panel(card, Color(0.07, 0.078, 0.075, 0.95), Color(0.28, 0.24, 0.17, 0.7))
	var box := card.get_theme_stylebox("panel") as StyleBoxFlat
	box.set_content_margin_all(9)
	box.content_margin_left = 16
	box.content_margin_right = 16
	var line := HBoxContainer.new()
	line.layout_direction = Control.LAYOUT_DIRECTION_LTR
	card.add_child(line)
	var cap := Label.new()
	cap.text = key
	cap.custom_minimum_size.x = 120
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_override("font", FONT_LATIN)
	cap.add_theme_color_override("font_color", Color(0.1, 0.08, 0.05))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.82, 0.68, 0.44)
	style.set_corner_radius_all(5)
	cap.add_theme_stylebox_override("normal", style)
	line.add_child(cap)
	var label := _make_label(action, 20)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.add_child(label)
	return card

func _build_controls_panel() -> void:
	controls_panel = _subpanel("راهنمای کنترل‌ها", 640)
	var col := controls_panel.get_child(0) as VBoxContainer
	for row in [["حرکت", "W A S D"], ["نگاه کردن", "Mouse"], ["تعامل", "E"], ["دویدن", "Shift"],
			["دفترچه و کوله‌پشتی", "Tab"], ["منوی مکث", "Esc"], ["چراغ‌قوه", "L"], ["تمام‌صفحه", "F12"]]:
		col.add_child(_control_card(row[0], row[1]))
	col.add_child(_make_button("بازگشت", func(): _show_panel("back")))

func _build_about_panel() -> void:
	about_panel = _subpanel("دربارهٔ بازی", 700)
	var col := about_panel.get_child(0) as VBoxContainer
	var story := _make_label("«آب سیاه» داستانی خیالی است، الهام‌گرفته از فولکلور و باورهای محلی ایران؛ داستانی دربارهٔ آب، خاطره، ترس و مرز میان جهان انسان‌ها و جهانی ناشناخته.\n\nدر سرابان، روستایی در حاشیهٔ کویر، نسل‌ها به قناتی کهن وابسته بوده‌اند. اما دربارهٔ آب رسم‌هایی هست که کسی حاضر به توضیحشان نیست.\n\nمی‌گویند شب‌ها آب همیشه مال آدم‌ها نیست.", 18)
	story.custom_minimum_size.x = 540
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(story)
	col.add_child(_make_label("سازنده: امیرحسین اسدپور", 20))
	var link := LinkButton.new()
	link.text = "GitHub  ·  github.com/Amirhosin282"
	link.uri = "https://github.com/Amirhosin282"
	link.add_theme_font_override("font", FONT_LATIN)
	link.add_theme_font_size_override("font_size", 17)
	link.add_theme_color_override("font_color", Color(0.78, 0.66, 0.43))
	col.add_child(link)
	col.add_child(_make_button("بازگشت", func(): _show_panel("back")))

# ---------------------------------------------------------------- panel routing

func _show_panel(which: String, origin := "") -> void:
	if origin != "":
		panel_origin = origin
	menu_panel.visible = in_menu and (which == "menu")
	pause_panel.visible = (not in_menu) and (which == "pause") and not notebook_open
	settings_panel.visible = which == "settings"
	controls_panel.visible = which == "controls"
	about_panel.visible = which == "about"
	if which != "menu":
		menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if audio:
		audio.ui("click")

func _open_pause() -> void:
	if document_panel.visible or notebook_open or ending_open:
		return
	is_paused = true
	get_tree().paused = true
	pause_panel.show()
	settings_panel.hide()
	controls_panel.hide()
	about_panel.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_interaction_hint("")
	if audio:
		audio.start_music("music/menu_theme.ogg", -12.0, 1.2)

func _resume_game() -> void:
	pause_panel.hide()
	settings_panel.hide()
	controls_panel.hide()
	about_panel.hide()
	document_panel.hide()
	is_paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if audio:
		audio.stop_music(0.8)

# ---------------------------------------------------------------- settings

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		brightness_slider.value = cfg.get_value("video", "brightness", 1.0)
		master_slider.value = cfg.get_value("audio", "master", 1.0)
		ambience_slider.value = cfg.get_value("audio", "ambience", 0.85)
		music_slider.value = cfg.get_value("audio", "music", 0.7)
		sensitivity_slider.value = cfg.get_value("input", "sensitivity", 0.0018)
		var fs: bool = cfg.get_value("video", "fullscreen", false)
		fullscreen_check.set_pressed_no_signal(fs)
		_set_fullscreen(fs)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "brightness", brightness_slider.value if brightness_slider else 1.0)
	cfg.set_value("audio", "master", master_slider.value if master_slider else 1.0)
	cfg.set_value("audio", "ambience", ambience_slider.value if ambience_slider else 0.85)
	cfg.set_value("audio", "music", music_slider.value if music_slider else 0.7)
	cfg.set_value("input", "sensitivity", sensitivity_slider.value if sensitivity_slider else 0.0018)
	cfg.set_value("video", "fullscreen", _is_fullscreen())
	cfg.save(SETTINGS)

func _on_brightness_changed(value: float) -> void:
	world_environment.environment.adjustment_brightness = value
	_save_settings()

func _on_master_changed(value: float) -> void:
	AudioServer.set_bus_volume_linear(master_bus, value)
	_save_settings()

func _on_ambience_changed(value: float) -> void:
	if ambience_bus >= 0:
		AudioServer.set_bus_volume_linear(ambience_bus, value)
	_save_settings()

func _on_music_changed(value: float) -> void:
	var mb := AudioServer.get_bus_index("Music")
	if mb >= 0:
		AudioServer.set_bus_volume_linear(mb, value)
	_save_settings()

func _on_sensitivity_changed(value: float) -> void:
	if is_instance_valid(player):
		player.set_mouse_sensitivity(value)
	_save_settings()

# ---------------------------------------------------------------- level events

func on_level_started(lvl: int, title: String) -> void:
	_apply_ambience(lvl)
	if not in_menu:
		_show_toast(title)

func _apply_ambience(lvl: int) -> void:
	if _ambience_level == lvl:
		return
	_ambience_level = lvl
	if audio == null:
		return
	audio.unloop_all(0.8)
	match lvl:
		1:
			audio.loop("ambience/wind_desert.ogg", -15.0, 2.0)
			audio.loop("ambience/village_night.ogg", -17.0, 2.0)
		2:
			audio.loop("ambience/bathhouse.ogg", -11.0, 2.0)
			audio.loop("ambience/room_tone.ogg", -20.0, 2.0)
		3:
			audio.loop("ambience/qanat_underground.ogg", -12.0, 2.0)
			audio.loop("ambience/water_channel_loop.ogg", -21.0, 2.0)
		4:
			audio.loop("ambience/black_water.ogg", -10.0, 2.0)

func set_interaction_hint(item_name: String) -> void:
	if not is_instance_valid(hint_panel):
		return
	hint_panel.visible = not item_name.is_empty() and not is_paused and not in_menu and not document_open and not notebook_open and not ending_open
	if hint_label:
		hint_label.text = "E  —  " + item_name

func _show_toast(message: String) -> void:
	if not is_instance_valid(toast_label):
		return
	toast_label.text = message
	toast_label.modulate.a = 1.0
	var timer := get_tree().create_timer(3.4)
	timer.timeout.connect(func():
		if is_instance_valid(toast_label):
			toast_label.text = ""
	)


# ---------------------------------------------------------------- dev: story smoke test

func _take(id: String) -> bool:
	var it = levels.items.get(id)
	if it == null:
		print("STORY MISSING ITEM: ", id)
		return false
	it.interact()
	await get_tree().process_frame
	if document_open:
		_close_document()
	await get_tree().process_frame
	return true

func _smoke_story() -> void:
	await get_tree().process_frame
	levels.start_new_game()
	_enter_game()
	await get_tree().process_frame
	for id in ["book1", "photo", "tape1", "key", "basin"]:
		await _take(id)
	print("STORY found after village: ", levels.found)
	await get_tree().create_timer(2.7, true).timeout
	print("STORY howz dry: flag=", levels.flags.get("howz_dry", false), " water_hidden=", not levels.howz_water.visible)
	# night: Bi Bi Sakineh is asleep at home and not in the mosque
	print("STORY clock=", int(levels.minutes / 60.0), " daytime=", levels.is_daytime(), " at_home=", levels.sakineh_at_home())
	print("STORY night figures: sitting_visible=", levels.sek_home.visible, " asleep_visible=", levels.sek_home_sleep.visible, " mosque_visible=", levels.sek_mosque.visible)
	print("STORY door at night: «", levels.sakineh_door_gate(), "»")
	await _take("bed")
	print("STORY after sleep: clock=", int(levels.minutes / 60.0), " daytime=", levels.is_daytime(), " at_home=", levels.sakineh_at_home())
	print("STORY day figures: sitting_visible=", levels.sek_home.visible, " asleep_visible=", levels.sek_home_sleep.visible, " mosque_visible=", levels.sek_mosque.visible)
	print("STORY door by day: «", levels.sakineh_door_gate(), "»")
	levels.talk_mosque()
	await get_tree().process_frame
	if document_open:
		_close_document()
	print("STORY after mosque talk: found=", levels.found, " at_home=", levels.sakineh_at_home())
	levels.talk_home()
	await get_tree().process_frame
	if choosing:
		var btn: Button = choice_buttons[0]
		btn.pressed.emit()
		await get_tree().process_frame
		if document_open:
			_close_document()
	print("STORY after talk: trust=", levels.trust, " found=", levels.found)
	# stepping out of the mosque after meeting her springs the threshold scare
	player.position = Vector3(0.0, 1.0, -33.0)
	await get_tree().process_frame
	player.position = Vector3(0.0, 1.0, -29.0)
	await get_tree().process_frame
	await get_tree().create_timer(0.5, true).timeout
	print("STORY mosque scare: flag=", levels.flags.get("mosque_scare", false), " camera children=", player.camera.get_child_count())
	await get_tree().create_timer(1.0, true).timeout
	print("STORY mosque scare after 1s: camera children=", player.camera.get_child_count())
	await _take("bath_door")
	for i in 30:
		if levels.level == 2:
			break
		await get_tree().create_timer(0.1, true).timeout
	print("STORY level after bath_door: ", levels.level)
	await _take("clue")
	await _take("boiler")
	levels.jars = [1, 2, 0]
	for i in 3:
		while levels.jars[i] != [0, 1, 2][i]:
			await _take("jar%d" % i)
	print("STORY jars: ", levels.jars, " book2 in found: ", "book2" in levels.found)
	await get_tree().create_timer(1.6, true).timeout
	if document_open:
		_close_document()
	if levels.items.has("book2"):
		await _take("book2")
	print("STORY after jars: found=", levels.found)
	await _take("bath_exit")
	print("STORY level after exit: ", levels.level)
	await _take("qanat")
	for i in 30:
		if levels.level == 3:
			break
		await get_tree().create_timer(0.1, true).timeout
	print("STORY level after qanat: ", levels.level)
	for id in ["tape2", "confession", "echo"]:
		await _take(id)
	await _take("qanat_exit")
	print("STORY level after qanat_exit: ", levels.level)
	for id in ["book3", "letter", "valve-1", "valve1"]:
		await _take(id)
	levels.decide()
	await get_tree().process_frame
	print("STORY options: ", choice_buttons.size(), " knowledge=", levels.knowledge(), " mercy=", levels.mercy, " trust=", levels.trust)
	if choosing and choice_buttons.size() >= 3:
		choice_buttons[2].pressed.emit()
		await get_tree().process_frame
	print("STORY ending: ", levels.ending, " ending_open=", ending_open)
	print("STORY DONE")
	get_tree().quit()
