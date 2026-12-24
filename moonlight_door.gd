extends Node3D
## Hinge is at the left jamb. Swing toward the outside of the diner.
@export_range(1.7, 4.0) var trigger_distance := 2.45
@export_range(90, 720) var degrees_per_second := 390.0
@onready var rest := rotation.y

func _physics_process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null: return
	var offset := eye.global_position - global_position
	var open := Vector2(offset.x,offset.z).length() < trigger_distance + .38
	rotation.y = move_toward(rotation.y,rest - (PI*.5 if open else 0.0),deg_to_rad(degrees_per_second)*delta)
