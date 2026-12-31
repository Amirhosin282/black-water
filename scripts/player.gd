extends CharacterBody3D
# First-person controller: walk, sprint, mouse look, head bob, footsteps,
# interaction ray.

@export var walk_speed: float = 3.1
@export var sprint_speed: float = 4.8
@export var mouse_sensitivity: float = 0.0018
@export var gravity: float = 9.8
@export var acceleration: float = 18.0

var camera: Camera3D
var ray: RayCast3D
var pitch: float = 0.0
var motions := 0
var bob := 0.0
var step_at := 0
var game_ui: Node = null
var _was_moving := false

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0, 0.58, 0)
	camera.current = true
	camera.fov = 78.0
	add_child(camera)

	ray = RayCast3D.new()
	ray.name = "InteractionRay"
	ray.target_position = Vector3(0, 0, -2.8)
	ray.collision_mask = 1
	ray.enabled = true
	camera.add_child(ray)
	game_ui = get_tree().get_first_node_in_group("game_ui")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_add_shadow_body()

# A shadow-only humanoid silhouette: the camera never draws it, but every light
# with shadows on (moon, lanterns, torch) throws the player's shape onto the
# ground and walls.
func _add_shadow_body() -> void:
	var body := Node3D.new()
	body.name = "ShadowBody"
	add_child(body)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.04, 0.04, 0.05)
	mat.roughness = 0.9
	# torso
	_shadow_part(body, _capsule(0.17, 0.62), Vector3(0, 0.20, 0), mat)
	# shoulders
	var shoulders := _shadow_part(body, _capsule(0.125, 0.46), Vector3(0, 0.45, 0), mat)
	shoulders.rotation.z = PI * 0.5
	# neck + head
	_shadow_part(body, _capsule(0.055, 0.16), Vector3(0, 0.56, 0), mat)
	_shadow_part(body, _sphere(0.118), Vector3(0, 0.69, 0.0), mat)
	# arms hanging at the sides
	for side in [-1.0, 1.0]:
		var arm := _shadow_part(body, _capsule(0.052, 0.68), Vector3(side * 0.245, 0.13, 0.02), mat)
		arm.rotation.z = side * 0.10
		_shadow_part(body, _sphere(0.055), Vector3(side * 0.28, -0.22, 0.03), mat)
	# legs
	for side in [-1.0, 1.0]:
		_shadow_part(body, _capsule(0.078, 0.86), Vector3(side * 0.095, -0.47, 0), mat)

func _shadow_part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(mi)
	return mi

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	return m

func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m

func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.0005, 0.006)

func _notification(what: int) -> void:
	# Some Linux desktops refuse capture until the window has focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_inside_tree() and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		motions += 1
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.42, 1.42)
		camera.rotation.x = pitch
	if event.is_action_pressed("interact") and not event.is_echo():
		if _try_interact():
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.05

	move_and_slide()
	var moving := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	bob += moving * delta * TAU / 1.35
	var sway := Vector3(cos(bob * 0.5) * 0.035, sin(bob) * 0.055, 0) if moving > 0.2 else Vector3.ZERO
	camera.position = camera.position.lerp(Vector3(0, 0.58, 0) + sway, minf(10.0 * delta, 1.0))
	if int(bob / TAU) != step_at:
		step_at = int(bob / TAU)
		_play_step()
	_was_moving = moving > 0.2
	_update_interaction_hint()

func _play_step() -> void:
	var m := get_parent()
	if m and m.has_method("footstep_surface") and m.get("audio") != null:
		m.audio.footstep(m.footstep_surface(), global_position)

func _update_interaction_hint() -> void:
	ray.force_raycast_update()
	var target: Object = ray.get_collider() if ray.is_colliding() else null
	if game_ui == null:
		game_ui = get_tree().get_first_node_in_group("game_ui")
	if game_ui:
		var usable := target != null and target.has_method("get_interaction_label")
		game_ui.set_interaction_hint(target.get_interaction_label() if usable else "")

func _try_interact() -> bool:
	ray.force_raycast_update()
	var target := ray.get_collider() if ray.is_colliding() else null
	if target and target.has_method("interact"):
		target.interact()
		return true
	return false
