extends Node3D
## Lightweight blockout gait for the procedural dog silhouette.
## Replaced by a rig-driven AnimationTree once a verified dog rig is integrated.

@export var walk_frequency := 3.2
@export var run_frequency := 6.2
@export var leg_swing := 0.48
@export var body_bob := 0.035

var _phase := 0.0
var _legs: Dictionary = {}
var _body: Node3D
var _tail: Node3D

func _ready() -> void:
	for leg_name in ["FrontLeftLeg", "FrontRightLeg", "BackLeftLeg", "BackRightLeg"]:
		_legs[leg_name] = get_node_or_null(leg_name)
	_body = get_node_or_null("Body") as Node3D
	_tail = get_node_or_null("Tail") as Node3D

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
	var frequency := lerpf(walk_frequency, run_frequency, intensity)
	if swimming:
		frequency = 7.0
		intensity = 0.62
	if moving:
		_phase += delta * frequency
	var swing := sin(_phase) * leg_swing * intensity
	_set_leg_rotation("FrontLeftLeg", swing)
	_set_leg_rotation("BackRightLeg", swing)
	_set_leg_rotation("FrontRightLeg", -swing)
	_set_leg_rotation("BackLeftLeg", -swing)
	if is_instance_valid(_body):
		var bob := absf(sin(_phase * 2.0)) * body_bob * intensity if moving else 0.0
		_body.position.y = move_toward(_body.position.y, 0.02 + bob, delta * 0.22)
	if is_instance_valid(_tail):
		var target_tail := 1.95 + sin(_phase * 0.7) * 0.12 * intensity
		_tail.rotation.x = lerpf(_tail.rotation.x, target_tail, delta * 3.0)

func _set_leg_rotation(leg_name: String, value: float) -> void:
	var leg := _legs.get(leg_name) as Node3D
	if is_instance_valid(leg):
		leg.rotation.x = lerpf(leg.rotation.x, value, 12.0 * get_process_delta_time())
