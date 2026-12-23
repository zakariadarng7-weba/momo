extends CharacterBody3D
## Father dog actor for the peaceful family opening.
## The departure is a real in-world movement beat; the search phase is not
## entered until he has physically left the opening area.

signal departure_completed

@export var walk_speed := 2.15
@export var arrival_radius := 1.35
@export var look_at_player_distance := 10.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _departure_target := Vector3.ZERO
var _departing := false
var _departed := false
var _animation_player: AnimationPlayer
var _walk_animation := ""
var _sit_animation := ""
var _visual_motion: Node
var _departure_pause_remaining := 0.0

func _ready() -> void:
	add_to_group("father_dog")
	_animation_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	_walk_animation = _find_animation("walk")
	if _walk_animation.is_empty():
		_walk_animation = _find_animation("run")
	_sit_animation = _find_animation("sit")
	_visual_motion = get_node_or_null("DogVisual")

func begin_departure(destination: Vector3) -> bool:
	if _departing or _departed:
		return false
	_departure_target = destination
	_departing = true
	# A short, quiet pause lets the father look back at the mother before he
	# leaves. It is deliberately restrained and keeps the player in control.
	_departure_pause_remaining = 1.8
	if is_instance_valid(_animation_player) and not _sit_animation.is_empty():
		_animation_player.play(_sit_animation)
	elif is_instance_valid(_visual_motion) and _visual_motion.has_method("play_action_pose"):
		_visual_motion.play_action_pose("sit", _departure_pause_remaining)
	return true

func has_departed() -> bool:
	return _departed

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

	if _departing:
		if _departure_pause_remaining > 0.0:
			_departure_pause_remaining = maxf(0.0, _departure_pause_remaining - delta)
			velocity.x = move_toward(velocity.x, 0.0, 7.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 7.0 * delta)
			var mother := get_tree().get_first_node_in_group("player") as Node3D
			if is_instance_valid(mother):
				var farewell_direction := mother.global_position - global_position
				farewell_direction.y = 0.0
				if farewell_direction.length_squared() > 0.04:
					rotation.y = lerp_angle(rotation.y, atan2(-farewell_direction.x, -farewell_direction.z), minf(3.0 * delta, 1.0))
			move_and_slide()
			if _departure_pause_remaining <= 0.0 and is_instance_valid(_animation_player) and not _walk_animation.is_empty():
				_animation_player.play(_walk_animation)
			return
		var offset := _departure_target - global_position
		offset.y = 0.0
		if offset.length() <= arrival_radius:
			_departing = false
			_departed = true
			velocity.x = 0.0
			velocity.z = 0.0
			if is_instance_valid(_animation_player):
				_animation_player.stop()
			visible = false
			collision_layer = 0
			collision_mask = 0
			departure_completed.emit()
			return
		var direction := offset.normalized()
		velocity.x = move_toward(velocity.x, direction.x * walk_speed, 7.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * walk_speed, 7.0 * delta)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(7.0 * delta, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 6.0 * delta)
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if is_instance_valid(player) and global_position.distance_to(player.global_position) <= look_at_player_distance:
			var direction := player.global_position - global_position
			direction.y = 0.0
			if direction.length_squared() > 0.04:
				rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(2.2 * delta, 1.0))
	move_and_slide()

func _find_animation(fragment: String) -> String:
	if not is_instance_valid(_animation_player):
		return ""
	for animation_name in _animation_player.get_animation_list():
		if fragment in animation_name.to_lower():
			return animation_name
	return ""
