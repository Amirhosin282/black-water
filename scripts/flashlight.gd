extends Node3D
# Hand-held torch, toggled with L.
var beam := SpotLight3D.new()

func _ready() -> void:
	const P := preload("res://scripts/world/props.gd")
	const Kit := preload("res://scripts/world/kit.gd")
	position = Vector3(0.24, -0.22, -0.45)
	var body := Kit.cylinder(self, Vector3.ZERO, 0.032, 0.032, 0.24, P.flat(Color(0.12, 0.13, 0.14)))
	body.rotation.x = PI / 2
	var head := Kit.cylinder(self, Vector3(0, 0, -0.14), 0.05, 0.035, 0.07, P.flat(Color(0.35, 0.3, 0.2)))
	head.rotation.x = -PI / 2
	P.ball(self, Vector3(0.0, -0.045, 0.06), 0.055, P.flat(Color(0.55, 0.37, 0.26)))
	beam.position.z = -0.2
	beam.spot_range = 18.0
	beam.spot_angle = 28.0
	beam.light_energy = 3.0
	beam.light_color = Color(1.0, 0.93, 0.78)
	beam.shadow_enabled = true
	add_child(beam)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		beam.visible = not beam.visible
