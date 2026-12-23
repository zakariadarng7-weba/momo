extends Node
## Generic perception component for an authored human or animal observer.
## Attach as a child of a CharacterBody3D/Node3D with a forward-facing -Z axis.
## It does not invent patrol routes or move the actor; authored NPC AI owns that.

signal puppy_spotted(puppy: Node3D)
signal puppy_lost(puppy: Node3D)

@export_range(2.0, 40.0, 0.5) var vision_range := 13.0
@export_range(10.0, 180.0, 1.0) var vision_angle_degrees := 90.0
@export_range(0.1, 3.0, 0.05) var detection_seconds := 0.75
@export_range(0.1, 3.0, 0.05) var forget_seconds := 1.1
@export_range(1.0, 3.0, 0.05) var sneak_detection_multiplier := 1.7
@export_range(1.0, 3.0, 0.05) var stationary_detection_multiplier := 1.35
@export_range(0.3, 1.0, 0.05) var running_detection_multiplier := 0.65
@export var running_speed_threshold := 4.0
@export var walking_speed_threshold := 0.2
@export var eye_height := 1.45
@export var target_height := 0.38
@export var require_line_of_sight := true

var _detection_progress := 0.0
var _lost_progress := 0.0
var _spotted_target: Node3D
var _is_alerted := false

func _physics_process(delta: float) -> void:
	var observer := get_parent() as Node3D
	if not is_instance_valid(observer) or GameManager.story_phase != GameManager.StoryPhase.PUPPY_JOURNEY:
		return
	var puppy := _find_playable_puppy()
	if not is_instance_valid(puppy) or puppy.is_in_group("puppy_hidden"):
		_process_no_visual(delta)
		return
	if _can_see_target(observer, puppy):
		_lost_progress = 0.0
		var effective_time := _get_detection_time(puppy, observer)
		_detection_progress += delta
		if not _is_alerted and _detection_progress >= effective_time:
			_is_alerted = true
			_spotted_target = puppy
			puppy_spotted.emit(puppy)
			GameManager.set_message("Someone has spotted you. Find cover and stay out of sight.")
	else:
		_process_no_visual(delta)

func _get_detection_time(puppy: Node3D, observer: Node3D) -> float:
	var multiplier := 1.0
	var horizontal_speed := 0.0
	if puppy is CharacterBody3D:
		var movement := (puppy as CharacterBody3D).velocity
		movement.y = 0.0
		horizontal_speed = movement.length()
	if puppy.is_in_group("puppy_sneaking"):
		multiplier *= sneak_detection_multiplier
		if horizontal_speed <= walking_speed_threshold:
			multiplier *= stationary_detection_multiplier
	elif horizontal_speed <= walking_speed_threshold:
		multiplier *= stationary_detection_multiplier
	elif horizontal_speed >= running_speed_threshold:
		multiplier *= running_detection_multiplier
	elif horizontal_speed > walking_speed_threshold:
		multiplier *= lerpf(1.0, running_detection_multiplier, clampf((horizontal_speed - walking_speed_threshold) / maxf(0.01, running_speed_threshold - walking_speed_threshold), 0.0, 1.0))
	var range_limit := vision_range
	if puppy.is_in_group("puppy_sneaking"):
		range_limit *= 0.55
	var distance := observer.global_position.distance_to(puppy.global_position)
	var distance_factor := lerpf(0.65, 1.0, clampf(distance / maxf(range_limit, 0.01), 0.0, 1.0))
	return maxf(0.12, detection_seconds * multiplier * distance_factor)

func _process_no_visual(delta: float) -> void:
	_detection_progress = maxf(0.0, _detection_progress - delta * 0.8)
	if not _is_alerted:
		return
	_lost_progress += delta
	if _lost_progress >= forget_seconds:
		_is_alerted = false
		_lost_progress = 0.0
		_detection_progress = 0.0
		var previous := _spotted_target
		_spotted_target = null
		puppy_lost.emit(previous)
		GameManager.set_message("You are out of sight. Keep low and move carefully.")

func _find_playable_puppy() -> Node3D:
	for candidate in get_tree().get_nodes_in_group("playable_puppy"):
		if candidate is Node3D and candidate.is_in_group("player"):
			return candidate as Node3D
	return null

func _can_see_target(observer: Node3D, puppy: Node3D) -> bool:
	var origin := observer.global_position + Vector3.UP * eye_height
	var target := puppy.global_position + Vector3.UP * target_height
	var offset := target - origin
	var distance := offset.length()
	var range_limit := vision_range
	var angle_limit := vision_angle_degrees
	if puppy.is_in_group("puppy_sneaking"):
		range_limit *= 0.55
		angle_limit *= 0.72
	if distance > range_limit or distance < 0.05:
		return false
	var forward := -observer.global_basis.z
	if forward.normalized().dot(offset.normalized()) < cos(deg_to_rad(angle_limit * 0.5)):
		return false
	if not require_line_of_sight:
		return true
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if observer is CollisionObject3D:
		query.exclude = [observer.get_rid()]
	var hit := observer.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == puppy
