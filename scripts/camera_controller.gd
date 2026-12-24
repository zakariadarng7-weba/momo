extends Node
## Shared third-person mouse-look module for the mother and puppy controllers.

@export var actor: CharacterBody3D
@export var camera_pivot: Node3D
@export var mouse_sensitivity := 0.0022
@export_range(-1.5, 0.0, 0.01) var minimum_pitch := -1.05
@export_range(0.0, 1.5, 0.01) var maximum_pitch := 0.65
@export var look_pitch := -0.12
@export var active := true

func _ready() -> void:
	if is_instance_valid(camera_pivot):
		camera_pivot.rotation.x = look_pitch


func set_active(enabled: bool) -> void:
	active = enabled


func _unhandled_input(event: InputEvent) -> void:
	if not active or get_tree().paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not is_instance_valid(actor) or not is_instance_valid(camera_pivot):
		return
	if event is InputEventMouseMotion:
		actor.rotate_y(-event.relative.x * mouse_sensitivity)
		look_pitch = clampf(look_pitch - event.relative.y * mouse_sensitivity, minimum_pitch, maximum_pitch)
		camera_pivot.rotation.x = look_pitch
