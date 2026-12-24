extends Node3D
## Lightweight blockout gait for the procedural dog silhouette.
## Replaced by a rig-driven AnimationTree once a verified dog rig is integrated.

@export var walk_frequency := 3.2
@export var run_frequency := 6.2
@export var leg_swing := 0.48
@export var body_bob := 0.035

var _phase := 0.0
var _legs: Dictionary = {}
var _ears: Dictionary = {}
var _ear_base_rotations: Dictionary = {}
var _body: Node3D
var _tail: Node3D
var _head: Node3D
var _base_head_rotation := Vector3.ZERO
var _base_body_y := 0.02
var _base_tail_rotation := Vector3(1.95, 0.0, 0.0)
var _base_body_rotation := Vector3.ZERO
var _base_head_position := Vector3.ZERO
var _fatigue_blend := 0.0
var _action_pose := ""
var _action_timer := 0.0
var _idle_phase := 0.0
var _idle_rng := RandomNumberGenerator.new()
var _idle_look_timer := 0.0
var _idle_look_offset := Vector2.ZERO
var _idle_look_target := Vector2.ZERO

func _ready() -> void:
	_idle_rng.randomize()
	_idle_phase = _idle_rng.randf_range(0.0, TAU)
	_idle_look_timer = _idle_rng.randf_range(1.5, 4.0)
	for leg_name in ["FrontLeftLeg", "FrontRightLeg", "BackLeftLeg", "BackRightLeg"]:
		_legs[leg_name] = get_node_or_null(leg_name)
	for ear_name in ["EarLeft", "EarRight"]:
		var ear := get_node_or_null(ear_name) as Node3D
		_ears[ear_name] = ear
		if is_instance_valid(ear):
			_ear_base_rotations[ear_name] = ear.rotation
	_body = get_node_or_null("Body") as Node3D
	_tail = get_node_or_null("Tail") as Node3D
	_head = get_node_or_null("Head") as Node3D
	if is_instance_valid(_head):
		_base_head_rotation = _head.rotation
	if is_instance_valid(_body):
		_base_body_y = _body.position.y
		_base_body_rotation = _body.rotation
	if is_instance_valid(_head):
		_base_head_position = _head.position
	if is_instance_valid(_tail):
		_base_tail_rotation = _tail.rotation

func play_action_pose(action_name: String, duration: float = 1.5) -> void:
	_action_pose = action_name
	_action_timer = duration

func clear_action_pose() -> void:
	_action_pose = ""
	_action_timer = 0.0

func _process(delta: float) -> void:
	var actor := get_parent() as Node3D
	while is_instance_valid(actor) and not (actor is CharacterBody3D):
		actor = actor.get_parent() as Node3D
	if not is_instance_valid(actor):
		return
	var body_actor := actor as CharacterBody3D
	var speed := Vector2(body_actor.velocity.x, body_actor.velocity.z).length()
	var swimming := body_actor.is_in_group("swimming")
	var moving := speed > 0.12 or swimming
	var intensity := clampf(speed / 4.5, 0.0, 1.0)
	var stamina_ratio := 1.0
	if actor.has_method("get_stamina_ratio"):
		stamina_ratio = clampf(float(actor.get_stamina_ratio()), 0.0, 1.0)
	else:
		var puppy_controller := actor.get_node_or_null("PuppyPlayerController")
		if is_instance_valid(puppy_controller) and puppy_controller.has_method("get_stamina_ratio"):
			stamina_ratio = clampf(float(puppy_controller.get_stamina_ratio()), 0.0, 1.0)
	_fatigue_blend = move_toward(_fatigue_blend, 1.0 - stamina_ratio, delta * 0.28)
	if is_instance_valid(_head):
		_head.position.y = move_toward(_head.position.y, _base_head_position.y - _fatigue_blend * 0.055, delta * 0.45)
	var frequency := lerpf(walk_frequency, run_frequency, intensity)
	if swimming:
		frequency = 7.0
		intensity = 0.62
	_idle_phase += delta * (1.0 if not moving else 0.35)
	if moving:
		_phase += delta * frequency
	var swing := sin(_phase) * leg_swing * intensity
	_set_leg_rotation("FrontLeftLeg", swing)
	_set_leg_rotation("BackRightLeg", swing)
	_set_leg_rotation("FrontRightLeg", -swing)
	_set_leg_rotation("BackLeftLeg", -swing)
	if is_instance_valid(_body):
		var bob := absf(sin(_phase * 2.0)) * body_bob * intensity if moving else sin(_idle_phase * 1.8) * 0.012
		_body.position.y = move_toward(_body.position.y, _base_body_y + bob - _fatigue_blend * 0.025, delta * (0.22 if moving else 0.8))
		var gait_roll := sin(_phase) * 0.025 * intensity
		var tired_roll := _fatigue_blend * 0.035
		_body.rotation.z = lerpf(_body.rotation.z, _base_body_rotation.z + gait_roll + tired_roll, minf(5.0 * delta, 1.0))
	if is_instance_valid(_tail):
		var target_tail := _base_tail_rotation.x + sin(_phase * 0.7) * 0.12 * intensity
		if not moving and _action_timer <= 0.0:
			target_tail += sin(_idle_phase * 1.3) * 0.035
		_tail.rotation.x = lerpf(_tail.rotation.x, target_tail, delta * 3.0)
		if not moving and _action_timer <= 0.0:
			_tail.rotation.z = lerpf(_tail.rotation.z, sin(_idle_phase * 0.9) * 0.055, minf(2.0 * delta, 1.0))
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
		var target_head := _base_head_rotation
		if _action_pose == "sniff" or _action_pose == "drink":
			target_head.x += 0.48
		elif _action_pose == "bark":
			target_head.x -= 0.18
		elif _action_pose == "play":
			target_head.x -= 0.10
		if is_instance_valid(_head):
			_head.rotation = _head.rotation.lerp(target_head, minf(8.0 * delta, 1.0))
		if _action_pose == "sit":
			_set_leg_rotation("BackLeftLeg", -0.62)
			_set_leg_rotation("BackRightLeg", -0.62)
			_set_leg_rotation("FrontLeftLeg", 0.08)
			_set_leg_rotation("FrontRightLeg", 0.08)
		if is_instance_valid(_body):
			var target_body_y := _base_body_y - 0.10 if _action_pose == "sit" else _base_body_y
			if _action_pose == "play":
				target_body_y += absf(sin(_phase * 3.0 + _action_timer * 5.0)) * 0.07
			_body.position.y = move_toward(_body.position.y, target_body_y, delta * 0.75)
		if is_instance_valid(_tail) and (_action_pose == "play" or _action_pose == "bark"):
			_tail.rotation.z = sin(Time.get_ticks_msec() * 0.018) * 0.22
	else:
		_idle_look_timer -= delta
		if _idle_look_timer <= 0.0:
			_idle_look_target = Vector2(_idle_rng.randf_range(-0.035, 0.035), _idle_rng.randf_range(-0.055, 0.055))
			_idle_look_timer = _idle_rng.randf_range(1.8, 4.5)
		_idle_look_offset = _idle_look_offset.lerp(_idle_look_target, minf(1.8 * delta, 1.0))
		if is_instance_valid(_head):
			var idle_head := _base_head_rotation + Vector3(_idle_look_offset.x + _fatigue_blend * 0.11, _idle_look_offset.y, 0.0)
			_head.rotation = _head.rotation.lerp(idle_head, minf(3.5 * delta, 1.0))
		if is_instance_valid(_body):
			_body.position.y = move_toward(_body.position.y, _base_body_y + sin(_idle_phase * 1.8) * 0.012, delta * 0.8)
		if is_instance_valid(_tail):
			var idle_tail := _base_tail_rotation
			idle_tail.x += sin(_idle_phase * 1.3) * 0.035 + _fatigue_blend * 0.10
			idle_tail.z = sin(_idle_phase * 0.9) * 0.055
			_tail.rotation = _tail.rotation.lerp(idle_tail, minf(2.5 * delta, 1.0))
		for ear_name in _ears:
			var ear := _ears[ear_name] as Node3D
			if is_instance_valid(ear):
				var base_rotation: Vector3 = _ear_base_rotations.get(ear_name, Vector3.ZERO)
				var side := -1.0 if ear_name == "EarLeft" else 1.0
				var ear_target := base_rotation + Vector3(sin(_idle_phase * 1.7 + side) * 0.018, 0.0, sin(_idle_phase * 1.1 + side) * 0.025)
				ear.rotation = ear.rotation.lerp(ear_target, minf(2.8 * delta, 1.0))

func _set_leg_rotation(leg_name: String, value: float) -> void:
	var leg := _legs.get(leg_name) as Node3D
	if is_instance_valid(leg):
		leg.rotation.x = lerpf(leg.rotation.x, value, 12.0 * get_process_delta_time())
