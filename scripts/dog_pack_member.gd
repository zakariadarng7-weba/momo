extends CharacterBody3D
## Lightweight autonomous puppy companion AI.
## This is a gameplay prototype, not a substitute for a rigged canine animation system.
## Puppies stay within a safe radius of their mother while occasionally exploring and resting.

enum PuppyState { FOLLOW, EXPLORE, REST, PLAY }

@export var follow_target: Node3D
@export var formation_offset := Vector3(0.0, 0.0, 2.0)
@export var move_speed := 2.8
@export var catchup_speed := 4.2
@export var stop_distance := 0.95
@export var separation_radius := 0.85
@export var wander_radius := 2.2
@export var maximum_roam_distance := 10.0
@export_range(0.1, 1.0, 0.05) var explore_chance := 0.30
@export_range(0.1, 1.0, 0.05) var rest_chance := 0.18

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _external_wind_velocity := Vector3.ZERO
@export var max_wind_drift_speed := 6.0
var _rng := RandomNumberGenerator.new()
var _state := PuppyState.FOLLOW
var _state_timer := 0.0
var _play_hop_timer := 0.0
var _play_time := 0.0
var _explore_target := Vector3.ZERO
var _visual_motion: Node
var _play_focus: Node3D
var _left_behind_by_flood := false
var _flood_safe_bank_position := Vector3.ZERO

func _ready() -> void:
	add_to_group("wind_reactive")
	add_to_group("dog_pack")
	_rng.randomize()
	_visual_motion = get_node_or_null("DogVisual")
	_state_timer = _rng.randf_range(2.0, 5.0)

## Called by the authored flood-crossing trigger. Puppies remain on the
## near bank instead of following the mother into the flood.
func stay_behind_after_flood_separation() -> void:
	_left_behind_by_flood = true
	_flood_safe_bank_position = global_position
	follow_target = null
	_play_time = 0.0
	_play_focus = null
	_state = PuppyState.REST
	_state_timer = 0.0
	_external_wind_velocity = Vector3.ZERO
	velocity.x = 0.0
	velocity.z = 0.0
	_clear_pose()

## Called when the mother returns within sight of the puppies after the flood.
## This is the reunion beat: all four can approach and recognise her again.
func rejoin_after_family_reunion(mother: Node3D) -> void:
	if not is_instance_valid(mother):
		return
	_left_behind_by_flood = false
	_flood_safe_bank_position = Vector3.ZERO
	follow_target = mother
	_state = PuppyState.FOLLOW
	_state_timer = 0.0
	_play_time = 0.0
	_play_focus = null
	_external_wind_velocity = Vector3.ZERO
	_clear_pose()

## During the capture, only the witnessing puppy follows the mother.
## The other puppies remain together at the reunion point.
func follow_mother_during_capture(mother: Node3D) -> void:
	rejoin_after_family_reunion(mother)

func respond_to_play(actor: Node3D) -> void:
	if not is_instance_valid(actor) or global_position.distance_to(actor.global_position) > 9.0:
		return
	_play_focus = actor
	_play_time = _rng.randf_range(2.2, 3.2)
	_play_hop_timer = 0.0
	_state = PuppyState.PLAY
	_state_timer = _play_time
	_face_toward(actor.global_position, get_physics_process_delta_time())
	_play_pose("play", _play_time)

func _physics_process(delta: float) -> void:
	if _left_behind_by_flood:
		# Story lock: these puppies remain at the safe bank. They must not
		# reacquire the mother, drift with storm wind, or follow the later player.
		var bank_offset := _flood_safe_bank_position - global_position
		bank_offset.y = 0.0
		if bank_offset.length() > 0.08:
			var correction := bank_offset.normalized() * minf(bank_offset.length() * 4.0, 2.0)
			velocity.x = correction.x
			velocity.z = correction.z
		else:
			velocity.x = 0.0
			velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.y = minf(velocity.y, 0.0)
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

	if _play_time > 0.0:
		_process_play(delta)
		_apply_pack_separation(delta)
		move_and_slide()
		return

	if not is_instance_valid(follow_target):
		follow_target = get_tree().get_first_node_in_group("player") as Node3D
		_brake(delta)
		move_and_slide()
		return

	_state_timer -= delta
	var mother_distance := _flat_distance_to(follow_target.global_position)
	if mother_distance > maximum_roam_distance:
		_state = PuppyState.FOLLOW
		_state_timer = 0.0

	if _state_timer <= 0.0:
		_choose_next_state(mother_distance)

	match _state:
		PuppyState.FOLLOW:
			_process_follow(delta)
		PuppyState.EXPLORE:
			_process_explore(delta)
		PuppyState.REST:
			_process_rest(delta)

	_apply_pack_separation(delta)
	move_and_slide()

func _choose_next_state(mother_distance: float) -> void:
	if mother_distance > 5.5 or _rng.randf() > 0.55:
		_state = PuppyState.FOLLOW
		_state_timer = _rng.randf_range(2.5, 5.0)
		return

	var roll := _rng.randf()
	if roll < rest_chance:
		_state = PuppyState.REST
		_state_timer = _rng.randf_range(1.8, 3.8)
		_play_pose("sit", _state_timer)
	elif roll < rest_chance + explore_chance:
		_state = PuppyState.EXPLORE
		_state_timer = _rng.randf_range(2.0, 4.0)
		var basis := follow_target.global_transform.basis
		var local_offset := formation_offset + Vector3(
			_rng.randf_range(-wander_radius, wander_radius),
			0.0,
			_rng.randf_range(-wander_radius, wander_radius)
		)
		_explore_target = follow_target.global_position + basis * local_offset
	else:
		_state = PuppyState.FOLLOW
		_state_timer = _rng.randf_range(2.0, 4.0)

func _process_follow(delta: float) -> void:
	var desired_position := follow_target.global_position + follow_target.global_transform.basis * formation_offset
	var offset := desired_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > stop_distance:
		var direction := offset.normalized()
		var speed := catchup_speed if distance > 6.0 else move_speed
		_steer(direction * speed, delta)
		_face_toward(global_position + direction, delta)
	else:
		_brake(delta)
		var mother_body := follow_target as CharacterBody3D
		var mother_motion := Vector2(mother_body.velocity.x, mother_body.velocity.z).length() if is_instance_valid(mother_body) else 0.0
		if mother_motion < 0.15 and _rng.randf() < delta * 0.18:
			_face_toward(follow_target.global_position, delta)

func _process_explore(delta: float) -> void:
	if _flat_distance_to(follow_target.global_position) > maximum_roam_distance * 0.72:
		_state = PuppyState.FOLLOW
		_state_timer = 0.0
		return
	var offset := _explore_target - global_position
	offset.y = 0.0
	if offset.length() < 0.55:
		_brake(delta)
		return
	var direction := offset.normalized()
	_steer(direction * move_speed * 0.72, delta)
	_face_toward(global_position + direction, delta)

func _process_rest(delta: float) -> void:
	_brake(delta)
	if is_instance_valid(follow_target) and _rng.randf() < delta * 0.12:
		_face_toward(follow_target.global_position, delta)

func _process_play(delta: float) -> void:
	_play_time = maxf(0.0, _play_time - delta)
	_play_hop_timer -= delta
	_brake(delta, 10.0)
	if is_on_floor() and _play_hop_timer <= 0.0:
		velocity.y = _rng.randf_range(1.25, 1.7)
		_play_hop_timer = _rng.randf_range(0.65, 0.95)
	var focus := _play_focus if is_instance_valid(_play_focus) else follow_target
	if is_instance_valid(focus):
		_face_toward(focus.global_position, delta)
	if _play_time <= 0.0:
		_state = PuppyState.FOLLOW
		_state_timer = _rng.randf_range(1.0, 2.5)
		_play_focus = null
		_clear_pose()

func _steer(target_velocity: Vector3, delta: float) -> void:
	velocity.x = move_toward(velocity.x, target_velocity.x + _external_wind_velocity.x, 8.5 * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z + _external_wind_velocity.z, 8.5 * delta)
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.4 * delta)

func _brake(delta: float, strength: float = 7.0) -> void:
	velocity.x = move_toward(velocity.x, _external_wind_velocity.x, strength * delta)
	velocity.z = move_toward(velocity.z, _external_wind_velocity.z, strength * delta)
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.4 * delta)

func _face_toward(target_position: Vector3, delta: float) -> void:
	var direction := target_position - global_position
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(8.0 * delta, 1.0))

func _flat_distance_to(target_position: Vector3) -> float:
	var offset := target_position - global_position
	offset.y = 0.0
	return offset.length()

func _apply_pack_separation(delta: float) -> void:
	var push := Vector3.ZERO
	for member in get_tree().get_nodes_in_group("dog_pack"):
		if member == self or not (member is Node3D):
			continue
		var away := global_position - member.global_position
		away.y = 0.0
		var distance := away.length()
		if distance > 0.01 and distance < separation_radius:
			push += away.normalized() * (separation_radius - distance)
	if push.length_squared() > 0.001:
		velocity.x += push.normalized().x * 1.4 * delta
		velocity.z += push.normalized().z * 1.4 * delta


## The flood Area3D targets the CharacterBody3D itself, so forward water
## ownership callbacks to the child player controller after the puppy handoff.
var _fallback_water_surface: Node3D

func set_water_state(active: bool, water_surface: Node3D) -> void:
	var puppy_controller := get_node_or_null("PuppyPlayerController")
	if is_instance_valid(puppy_controller) and puppy_controller.has_method("set_water_state"):
		puppy_controller.set_water_state(active, water_surface)
	elif active:
		_fallback_water_surface = water_surface
		add_to_group("swimming")
	elif _fallback_water_surface == water_surface:
		clear_water_state(water_surface)


## Match the source-volume contract used by both playable controllers.
func clear_water_state(water_surface: Node3D) -> void:
	var puppy_controller := get_node_or_null("PuppyPlayerController")
	if is_instance_valid(puppy_controller) and puppy_controller.has_method("clear_water_state"):
		puppy_controller.clear_water_state(water_surface)
		return
	if _fallback_water_surface != water_surface:
		return
	_fallback_water_surface = null
	remove_from_group("swimming")

func apply_wind_force(force: Vector3, delta: float) -> void:
	if _left_behind_by_flood:
		return
	var player_controller := get_node_or_null("PuppyPlayerController")
	if is_instance_valid(player_controller) and player_controller.has_method("apply_wind_force"):
		player_controller.apply_wind_force(force, delta)
		return
	_external_wind_velocity += force * delta
	var horizontal := Vector2(_external_wind_velocity.x, _external_wind_velocity.z)
	if horizontal.length() > max_wind_drift_speed:
		horizontal = horizontal.normalized() * max_wind_drift_speed
	_external_wind_velocity.x = horizontal.x
	_external_wind_velocity.z = horizontal.y
	_external_wind_velocity.y = clampf(_external_wind_velocity.y, -1.5, 1.5)

func _play_pose(action_name: String, duration: float) -> void:
	if not is_instance_valid(_visual_motion):
		_visual_motion = get_node_or_null("DogVisual")
	if is_instance_valid(_visual_motion) and _visual_motion.has_method("play_action_pose"):
		_visual_motion.play_action_pose(action_name, duration)

func _clear_pose() -> void:
	if is_instance_valid(_visual_motion) and _visual_motion.has_method("clear_action_pose"):
		_visual_motion.clear_action_pose()
