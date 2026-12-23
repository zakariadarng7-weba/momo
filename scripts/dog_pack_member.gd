extends CharacterBody3D

@export var follow_target: Node3D
@export var formation_offset := Vector3(0.0, 0.0, 2.0)
@export var move_speed := 2.8
@export var catchup_speed := 4.2
@export var stop_distance := 0.95
@export var separation_radius := 0.85
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _external_wind_velocity := Vector3.ZERO
var _play_time := 0.0
var _play_hop_timer := 0.0

func _ready() -> void:
	add_to_group("wind_reactive")

func respond_to_play(actor: Node3D) -> void:
	if not is_instance_valid(actor) or global_position.distance_to(actor.global_position) > 9.0:
		return
	_play_time = 2.8
	_play_hop_timer = 0.0
	look_at(Vector3(actor.global_position.x, global_position.y, actor.global_position.z), Vector3.UP)

func _physics_process(delta: float) -> void:
	if _play_time > 0.0:
		_play_time = maxf(0.0, _play_time - delta)
		_play_hop_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		elif _play_hop_timer <= 0.0:
			velocity.y = 1.65
			_play_hop_timer = 0.85
		move_and_slide()
		return
	if not is_instance_valid(follow_target):
		velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 6.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var desired_position := follow_target.global_position + follow_target.global_transform.basis * formation_offset
	var offset := desired_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > stop_distance:
		var direction := offset.normalized()
		var speed := catchup_speed if distance > 6.0 else move_speed
		velocity.x = move_toward(velocity.x, direction.x * speed + _external_wind_velocity.x, 9.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed + _external_wind_velocity.z, 9.0 * delta)
		_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.4 * delta)
		if direction.length_squared() > 0.01:
			look_at(global_position + direction, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, _external_wind_velocity.x, 9.0 * delta)
		velocity.z = move_toward(velocity.z, _external_wind_velocity.z, 9.0 * delta)
		_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.4 * delta)
	_apply_pack_separation(delta)
	move_and_slide()

func apply_wind_force(force: Vector3, delta: float) -> void:
	_external_wind_velocity += force * delta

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
