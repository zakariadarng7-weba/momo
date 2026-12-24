extends Node
## Shared physics behaviour for authored environmental obstacles.
## Story triggers and their timing remain owned by the calling encounter.

signal obstacle_released(obstacle: RigidBody3D, release_index: int)

@export_range(0.0, 2.0, 0.05) var random_lateral_impulse := 0.35
@export_range(0.0, 2.0, 0.05) var random_torque_impulse := 0.9
@export var downward_impulse_bias := -1.2

var _sequence_running := false

func release_rigid_body_sequence(
	obstacles: Array[Node3D],
	impulse_strength: float,
	release_interval: float
) -> void:
	if _sequence_running or not is_inside_tree():
		return
	_sequence_running = true
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var release_index := 0
	for obstacle in obstacles:
		if not is_inside_tree():
			break
		if not is_instance_valid(obstacle) or obstacle.is_queued_for_deletion():
			continue
		if not (obstacle is RigidBody3D):
			continue
		var body := obstacle as RigidBody3D
		body.freeze = false
		body.sleeping = false
		var direction := Vector3(
			rng.randf_range(-random_lateral_impulse, random_lateral_impulse),
			downward_impulse_bias,
			rng.randf_range(-random_lateral_impulse, random_lateral_impulse)
		).normalized()
		body.apply_central_impulse(direction * impulse_strength * body.mass * 0.08)
		body.apply_torque_impulse(Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0)
		) * random_torque_impulse)
		release_index += 1
		obstacle_released.emit(body, release_index)
		if release_interval > 0.0:
			await get_tree().create_timer(release_interval).timeout
	_sequence_running = false
