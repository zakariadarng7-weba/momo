extends Node3D
## Visual response node placed under a tree instance; it bends the parent canopy/trunk
## in response to the tornado's local wind field and eases back when the force passes.

@export var maximum_tilt := 0.28
@export var response_speed := 4.6
@export var recovery_speed := 0.82

var _wind := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _target: Node3D

func _ready() -> void:
	_target = get_parent() as Node3D
	if is_instance_valid(_target):
		_base_rotation = _target.rotation
	add_to_group("wind_reactive")

func apply_wind(force: Vector3) -> void:
	var horizontal := Vector3(force.x, 0.0, force.z)
	var desired := horizontal.limit_length(24.0) / 24.0
	_wind = _wind.lerp(desired, 0.35)

func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_wind = _wind.move_toward(Vector3.ZERO, recovery_speed * delta)
	var bend := Vector3(_wind.z, 0.0, -_wind.x) * maximum_tilt
	var target_rotation := _base_rotation + bend
	_target.rotation = _target.rotation.lerp(target_rotation, minf(response_speed * delta, 1.0))
