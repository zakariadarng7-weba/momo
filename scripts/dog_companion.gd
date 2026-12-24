extends CharacterBody3D

@export var follow_distance := 2.4
@export var move_speed := 3.5
@export var catchup_speed := 5.0
var player: Node3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("wind_reactive")
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var offset := player.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > follow_distance:
		var direction := offset.normalized()
		var speed := catchup_speed if distance > 7.0 else move_speed
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	move_and_slide()
