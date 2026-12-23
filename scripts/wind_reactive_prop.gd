extends Node3D
## Smooth wind receiver for an imported tree or canopy pivot.
## Incoming gusts update a target vector; the visible bend follows it and recovers
## only after the wind field has moved away.

@export_range(0.01, 1.2, 0.01) var maximum_tilt := 0.28
@export_range(0.1, 15.0, 0.1) var response_speed := 4.6
@export_range(0.1, 8.0, 0.1) var recovery_speed := 0.82
@export_range(1.0, 60.0, 1.0) var wind_reference_force := 24.0

var _wind := Vector3.ZERO
var _wind_target := Vector3.ZERO
var _base_rotation := Vector3.ZERO
var _target: Node3D

func _ready() -> void:
	_target = get_parent() as Node3D
	if is_instance_valid(_target):
		_base_rotation = _target.rotation
	add_to_group("wind_reactive")

func apply_wind(force: Vector3) -> void:
	var horizontal := Vector3(force.x, 0.0, force.z)
	_wind_target = horizontal.limit_length(wind_reference_force) / wind_reference_force

func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	# Let the requested bend follow incoming gusts. Only the target decays,
	# preventing recovery from cancelling the gust during every render frame.
	_wind_target = _wind_target.move_toward(Vector3.ZERO, recovery_speed * delta)
	var follow := minf(response_speed * delta, 1.0)
	_wind = _wind.lerp(_wind_target, follow)
	var bend := Vector3(_wind.z, 0.0, -_wind.x) * maximum_tilt
	var target_rotation := _base_rotation + bend
	_target.rotation = _target.rotation.lerp(target_rotation, follow)
