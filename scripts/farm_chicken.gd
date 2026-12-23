extends CharacterBody3D
## Farm chicken: autonomous peck/wander/flee behaviour and a real steal interaction.
## The current mesh is deliberately a blockout; replace it with the verified rigged chicken asset.

@export var pen_center := Vector3(30.0, 0.0, 6.0)
@export var pen_half_size := Vector2(5.5, 4.0)
@export var wander_speed := 1.05
@export var flee_speed := 4.2

var state := "peck"
var state_time := 0.0
var _wander_target := Vector3.ZERO
var _visual: Node3D
var _collision: CollisionShape3D
var _animal_ai: Node
var _nearby_player: Node3D
var _carried := false
var _farm_root: Node3D
var _bark_flee_time := 0.0

func _ready() -> void:
	add_to_group("farm_chickens")
	_farm_root = get_tree().get_first_node_in_group("farm_activity") as Node3D
	_collision = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.22
	shape.height = 0.48
	_collision.shape = shape
	_collision.position.y = 0.24
	add_child(_collision)
	_build_blockout_visual()
	_setup_proximity()
	_choose_wander_target()

func _build_blockout_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Chicken_Blockout"
	add_child(_visual)
	var feather := StandardMaterial3D.new()
	feather.albedo_color = [Color(0.91, 0.88, 0.78), Color(0.72, 0.43, 0.25), Color(0.83, 0.72, 0.52)][randi() % 3]
	feather.roughness = 0.95
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.68, 0.12, 0.09)
	var beak_mat := StandardMaterial3D.new()
	beak_mat.albedo_color = Color(0.92, 0.62, 0.12)
	_add_sphere(_visual, Vector3(0, 0.27, 0), Vector3(0.27, 0.31, 0.36), feather)
	_add_sphere(_visual, Vector3(0, 0.52, -0.23), Vector3(0.15, 0.17, 0.16), feather)
	_add_sphere(_visual, Vector3(0, 0.68, -0.25), Vector3(0.07, 0.09, 0.06), red)
	_add_sphere(_visual, Vector3(0, 0.49, -0.38), Vector3(0.09, 0.045, 0.10), beak_mat)
	for side in [-1.0, 1.0]:
		_add_box(_visual, Vector3(side * 0.10, 0.08, 0.01), Vector3(0.045, 0.16, 0.045), beak_mat)

func _add_sphere(parent: Node3D, pos: Vector3, scale_value: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	mesh.mesh = sphere
	mesh.position = pos
	mesh.scale = scale_value
	mesh.material_override = material
	parent.add_child(mesh)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)

func _setup_proximity() -> void:
	_animal_ai = Node.new()
	_animal_ai.name = "AnimalAI"
	_animal_ai.set_script(load("res://scripts/animal_ai.gd"))
	_animal_ai.set("detection_radius", 3.4)
	_animal_ai.set("actor_group", "player")
	_animal_ai.set("collision_mask", 1)
	_animal_ai.connect("actor_entered", _on_animal_entered)
	_animal_ai.connect("actor_exited", _on_animal_exited)
	add_child(_animal_ai)

func _on_animal_entered(actor: Node3D) -> void:
	if is_instance_valid(actor) and actor.is_in_group("player"):
		_nearby_player = actor

func _on_animal_exited(actor: Node3D) -> void:
	if actor == _nearby_player:
		_nearby_player = null

func react_to_bark(actor: Node3D) -> void:
	if _carried or not is_instance_valid(actor):
		return
	var away := global_position - actor.global_position
	away.y = 0.0
	if away.length() > 12.0:
		return
	state = "flee"
	state_time = 0.0
	_bark_flee_time = 2.4
	if away.length_squared() > 0.01:
		_wander_target = global_position + away.normalized() * 5.0

func get_interaction_label() -> String:
	return "STEAL CHICKEN"

func interact(actor: Node3D) -> void:
	if _carried:
		return
	if global_position.distance_to(actor.global_position) > 2.8:
		GameManager.set_message("Move closer to the chicken.")
		return
	_carried = true
	state = "carried"
	set_physics_process(false)
	if is_instance_valid(_animal_ai):
		_animal_ai.set_sensing_enabled(false)
	_collision.set_deferred("disabled", true)
	reparent(actor, false)
	position = Vector3(0.0, 0.72, -0.48)
	rotation = Vector3.ZERO
	GameManager.set_message("You stole a chicken! Run back toward the meadow!")
	var farm := get_tree().get_first_node_in_group("farm_activity")
	if farm != null and farm.has_method("on_chicken_stolen"):
		farm.on_chicken_stolen(self, actor)

func release(at: Vector3) -> void:
	if not _carried:
		return
	if is_instance_valid(_farm_root):
		reparent(_farm_root, true)
	global_position = at
	_carried = false
	state = "recover"
	state_time = 0.0
	_collision.set_deferred("disabled", false)
	if is_instance_valid(_animal_ai):
		_animal_ai.set_sensing_enabled(true)
	set_physics_process(true)
	GameManager.set_message("The chicken has escaped back to the farm.")

func _choose_wander_target() -> void:
	_wander_target = pen_center + Vector3(
		randf_range(-pen_half_size.x, pen_half_size.x),
		0.0,
		randf_range(-pen_half_size.y, pen_half_size.y)
	)

func _physics_process(delta: float) -> void:
	state_time += delta
	if not is_instance_valid(_nearby_player):
		_nearby_player = null
	var desired := Vector3.ZERO
	var speed := wander_speed
	if is_instance_valid(_nearby_player):
		var away := global_position - _nearby_player.global_position
		away.y = 0.0
		if away.length() < 3.1:
			state = "flee"
			desired = away.normalized()
			speed = flee_speed
		elif state == "flee" and _bark_flee_time <= 0.0:
			state = "recover"
			state_time = 0.0
			_choose_wander_target()
	elif state == "flee" and _bark_flee_time <= 0.0:
		# The player has left the sensing radius. End the proximity-flee state
		# instead of leaving the chicken stuck in a permanent zero-velocity flee.
		state = "recover"
		state_time = 0.0
		_choose_wander_target()
	if state == "flee" and _bark_flee_time > 0.0:
		_bark_flee_time = maxf(0.0, _bark_flee_time - delta)
		desired = (_wander_target - global_position).normalized()
		speed = flee_speed
	if state == "peck" or state == "recover":
		if state_time > 1.7:
			state = "wander"
			state_time = 0.0
			_choose_wander_target()
	elif state == "wander":
		var to_target := _wander_target - global_position
		to_target.y = 0.0
		if to_target.length() < 0.45 or state_time > 5.0:
			state = "peck"
			state_time = 0.0
		else:
			desired = to_target.normalized()
	elif state == "flee":
		pass
	var boundary := global_position - pen_center
	if absf(boundary.x) > pen_half_size.x - 0.25:
		desired.x = -signf(boundary.x)
	if absf(boundary.z) > pen_half_size.y - 0.25:
		desired.z = -signf(boundary.z)
	desired = desired.normalized()
	velocity.x = move_toward(velocity.x, desired.x * speed, 9.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z * speed, 9.0 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	if desired.length_squared() > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(desired.x, desired.z), 8.0 * delta)
	_visual.position.y = 0.035 + absf(sin(Time.get_ticks_msec() * 0.012)) * (0.045 if state == "flee" else 0.012)
