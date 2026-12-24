extends CharacterBody3D
## Farmer AI: patrols the chicken pen, reacts to theft, chases the mother and returns home.
## Character geometry is a temporary blockout until the human rig and animation library are validated.

@export var home := Vector3(30.0, 0.0, 13.0)
@export var safe_meadow_x := 13.0
@export var walk_speed := 1.65
@export var chase_speed := 5.8

var state := "patrol"
var target: Node3D
var stolen_chicken: Node3D
var _state_time := 0.0
var _patrol_target := Vector3.ZERO
var _model: Node3D
var _shout_label: Label3D

func _ready() -> void:
	add_to_group("farm_farmer")
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	add_child(collision)
	_build_blockout_model()
	_choose_patrol_target()

func _build_blockout_model() -> void:
	_model = Node3D.new()
	_model.name = "Farmer_Visual_Blockout"
	add_child(_model)
	var clothes := StandardMaterial3D.new()
	clothes.albedo_color = Color(0.42, 0.24, 0.15)
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color(0.18, 0.25, 0.29)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.53, 0.39)
	var hat := StandardMaterial3D.new()
	hat.albedo_color = Color(0.25, 0.18, 0.10)
	_add_capsule(_model, Vector3(0, 0.98, 0), 0.29, 0.78, clothes)
	_add_sphere(_model, Vector3(0, 1.62, 0), Vector3(0.22, 0.25, 0.22), skin)
	_add_cylinder(_model, Vector3(0, 1.83, 0), 0.27, 0.10, hat)
	for side in [-1.0, 1.0]:
		_add_capsule(_model, Vector3(side * 0.14, 0.39, 0), 0.075, 0.65, trousers)
		_add_capsule(_model, Vector3(side * 0.38, 1.02, 0), 0.07, 0.58, clothes)
	_shout_label = Label3D.new()
	_shout_label.text = ""
	_shout_label.font_size = 72
	_shout_label.pixel_size = 0.008
	_shout_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shout_label.position.y = 2.15
	_shout_label.modulate = Color(1.0, 0.82, 0.45)
	add_child(_shout_label)

func _add_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh.mesh = capsule
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)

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

func _add_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	mesh.mesh = cylinder
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)

func alert(who: Node3D, chicken: Node3D) -> void:
	target = who
	stolen_chicken = chicken
	state = "chase"
	_state_time = 0.0
	_shout("HEY! Put that chicken down!")
	GameManager.set_message("The farmer spotted you and is chasing you! Escape toward the meadow.")

func _shout(message: String) -> void:
	_shout_label.text = message
	_shout_label.visible = true
	get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(_shout_label):
			_shout_label.text = ""
	)

func _choose_patrol_target() -> void:
	_patrol_target = home + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-2.5, 2.5))

func _physics_process(delta: float) -> void:
	_state_time += delta
	var desired := Vector3.ZERO
	var speed := walk_speed
	if state == "chase":
		if not is_instance_valid(target):
			_begin_return()
		else:
			var to_target := target.global_position - global_position
			to_target.y = 0.0
			var distance := to_target.length()
			desired = to_target.normalized()
			speed = chase_speed
			if distance < 1.55:
				_catch_player()
			elif target.global_position.x < safe_meadow_x or distance > 38.0:
				_shout("...")
				_begin_return()
	elif state == "return":
		var home_delta := home - global_position
		home_delta.y = 0.0
		if home_delta.length() < 0.8:
			state = "patrol"
			_state_time = 0.0
			_choose_patrol_target()
		else:
			desired = home_delta.normalized()
			speed = walk_speed * 1.5
	else:
		var patrol_delta := _patrol_target - global_position
		patrol_delta.y = 0.0
		if patrol_delta.length() < 0.7 or _state_time > 4.0:
			_state_time = 0.0
			_choose_patrol_target()
		else:
			desired = patrol_delta.normalized()
	velocity.x = move_toward(velocity.x, desired.x * speed, 8.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z * speed, 8.0 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	if desired.length_squared() > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(desired.x, desired.z), 9.0 * delta)

func _catch_player() -> void:
	if is_instance_valid(target) and target is CharacterBody3D:
		var player := target as CharacterBody3D
		var away := player.global_position - global_position
		away.y = 0.0
		player.velocity += away.normalized() * 3.2
	if is_instance_valid(stolen_chicken) and stolen_chicken.has_method("release"):
		stolen_chicken.release(home + Vector3(0.0, 0.1, -1.0))
	GameManager.set_message("The farmer caught up. The chicken escaped; get away and try another time.")
	_shout("Go away!")
	_begin_return()

func _begin_return() -> void:
	state = "return"
	_state_time = 0.0
	target = null
	stolen_chicken = null
