extends Node3D
## Small, asynchronous shifts in posture, relative to the editor pose.
@export_range(0.0, 5.0) var sway_degrees := 1.6
@onready var rest := transform
@onready var phase := global_position.x * 2.7 + global_position.z

func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_squared_to(global_position) > 1600:
		return
	phase += delta
	transform = rest.rotated_local(Vector3.UP, deg_to_rad(sway_degrees) * sin(phase * .73))
	scale.y *= 1 + .003 * sin(phase * 2.13)
