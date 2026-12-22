extends Node3D

@export var tree_count := 42
@export var forest_radius := 48.0
var rng := RandomNumberGenerator.new()
var message_label: Label
var pause_layer: CanvasLayer

func _ready() -> void:
	rng.randomize()
	_setup_environment()
	_setup_ground()
	_spawn_world_asset()
	_spawn_forest()
	_spawn_player()
	_spawn_companion()
	_spawn_flower()
	_setup_hud()
	GameManager.set_message("The forest is quiet. Stay close, and keep moving.")
	GameManager.last_checkpoint = "forest_prologue"

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.035, 0.075, 0.10)
	sky_material.sky_horizon_color = Color(0.38, 0.40, 0.34)
	sky_material.ground_bottom_color = Color(0.025, 0.035, 0.03)
	sky_material.ground_horizon_color = Color(0.16, 0.19, 0.15)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.52, 0.48)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.42, 0.47, 0.43)
	environment.fog_density = 0.012
	environment.volumetric_fog_enabled = false
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -28, 0)
	sun.light_color = Color(1.0, 0.84, 0.66)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _setup_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "ForestGround"
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.145, 0.105)
	material.roughness = 1.0
	material.vertex_color_use_as_albedo = false
	mesh_instance.material_override = material
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(120, 0.5, 120)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)
	add_child(ground)

func _spawn_world_asset() -> void:
	_try_spawn_blend("res://world/Untitled.blend", Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3.ONE, "WorldModel")

func _spawn_forest() -> void:
	for i in range(tree_count):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(10.0, forest_radius)
		var pos := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if Vector2(pos.x, pos.z).length() < 7.5:
			continue
		var scale_factor := rng.randf_range(0.75, 1.45)
		var tree := _try_spawn_blend("res://tree/Untitled.blend", pos, Vector3(0, rng.randf_range(0, TAU), 0), Vector3.ONE * scale_factor, "Tree_%02d" % i)
		if tree == null:
			_spawn_fallback_tree(pos, scale_factor, i)

func _try_spawn_blend(path: String, pos: Vector3, rot: Vector3, scale_value: Vector3, node_name: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Model exists but did not import as a scene: " + path + ". Check Blender import support.")
		return null
	var instance := packed.instantiate()
	instance.name = node_name
	instance.position = pos
	instance.rotation = rot
	instance.scale = scale_value
	add_child(instance)
	return instance

func _spawn_fallback_tree(pos: Vector3, scale_factor: float, index: int) -> void:
	var root := Node3D.new()
	root.name = "FallbackTree_%02d" % index
	root.position = pos
	root.scale = Vector3.ONE * scale_factor
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 4.2
	trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.16, 0.105, 0.07)
	trunk.material_override = bark
	trunk.position.y = 2.1
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.1
	crown_mesh.height = 4.0
	crown.mesh = crown_mesh
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.10, 0.19 + rng.randf_range(0, 0.06), 0.12)
	leaves.roughness = 1.0
	crown.material_override = leaves
	crown.position.y = 4.5
	root.add_child(crown)
	add_child(root)

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.add_to_group("player")
	player.position = Vector3(0, 1.1, 7)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 0.62
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 0.18, 4.3)
	camera.rotation.y = PI
	camera.fov = 76
	pivot.add_child(camera)
	player.set_script(load("res://scripts/player_controller.gd"))
	add_child(player)

func _spawn_companion() -> void:
	var dog := CharacterBody3D.new()
	dog.name = "PuppyCompanion"
	dog.position = Vector3(1.8, 0.65, 9)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 0.85
	collision.shape = capsule
	dog.add_child(collision)
	var model := _try_spawn_blend("res://dogs/Untitled.blend", Vector3(1.8, 0.0, 9.0), Vector3.ZERO, Vector3.ONE * 0.55, "DogModel")
	if model:
		dog.add_child(model)
	else:
		_add_fallback_dog(dog)
	dog.set_script(load("res://scripts/dog_companion.gd"))
	add_child(dog)

func _add_fallback_dog(dog: Node3D) -> void:
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.38
	mesh.height = 1.0
	body.mesh = mesh
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color(0.42, 0.29, 0.18)
	body.material_override = fur
	body.rotation_degrees.z = 90
	body.position.y = 0.55
	dog.add_child(body)

func _spawn_flower() -> void:
	var flower := StaticBody3D.new()
	flower.name = "FirstFlower"
	flower.position = Vector3(2.6, 0.0, -5.0)
	flower.set_script(load("res://scripts/flower_interactable.gd"))
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.85
	collision.shape = shape
	collision.position.y = 0.45
	flower.add_child(collision)
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.025
	stem_mesh.bottom_radius = 0.035
	stem_mesh.height = 0.7
	stem.mesh = stem_mesh
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.18, 0.34, 0.15)
	stem.material_override = stem_material
	stem.position.y = 0.35
	flower.add_child(stem)
	var bloom := MeshInstance3D.new()
	bloom.name = "Bloom"
	var bloom_mesh := SphereMesh.new()
	bloom_mesh.radius = 0.19
	bloom_mesh.height = 0.24
	bloom.mesh = bloom_mesh
	var petals := StandardMaterial3D.new()
	petals.albedo_color = Color(0.88, 0.72, 0.48)
	petals.emission_enabled = true
	petals.emission = Color(0.55, 0.29, 0.10)
	petals.emission_energy_multiplier = 0.35
	bloom.material_override = petals
	bloom.position.y = 0.76
	flower.add_child(bloom)
	add_child(flower)
	_try_spawn_blend("res://flower/Untitled.blend", Vector3(2.6, 0, -5), Vector3.ZERO, Vector3.ONE * 0.3, "FlowerAsset")

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	message_label = Label.new()
	message_label.anchor_left = 0.08
	message_label.anchor_right = 0.92
	message_label.anchor_top = 0.82
	message_label.anchor_bottom = 0.94
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 19)
	message_label.add_theme_color_override("font_color", Color(0.92, 0.89, 0.79))
	layer.add_child(message_label)
	GameManager.story_message_changed.connect(_on_story_message_changed)
	_on_story_message_changed(GameManager.current_message)

func _on_story_message_changed(message: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = message

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			return
		_show_pause_menu()

func _show_pause_menu() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.02, 0.025, 0.94)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.anchor_left = 0.3
	title.anchor_right = 0.7
	title.anchor_top = 0.3
	title.anchor_bottom = 0.42
	panel.add_child(title)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.anchor_left = 0.4
	resume.anchor_right = 0.6
	resume.anchor_top = 0.52
	resume.anchor_bottom = 0.60
	panel.add_child(resume)
	resume.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		layer.queue_free()
	)
	var save := Button.new()
	save.text = "SAVE"
	save.anchor_left = 0.4
	save.anchor_right = 0.6
	save.anchor_top = 0.63
	save.anchor_bottom = 0.71
	panel.add_child(save)
	save.pressed.connect(func():
		GameManager.save_game()
		GameManager.set_message("Progress saved.")
	)
