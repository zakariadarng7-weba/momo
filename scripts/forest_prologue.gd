extends Node3D

@export var tree_count := 42
@export var forest_radius := 48.0
var rng := RandomNumberGenerator.new()
var message_label: Label

func _ready() -> void:
	rng.randomize()
	_setup_environment()
	AudioDirector.start_forest()
	if GameManager.last_checkpoint == "storm_front":
		AudioDirector.enter_storm()
	_setup_ground()
	_try_spawn_blend("res://world/Untitled.blend", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "WorldModel")
	_spawn_forest()
	_spawn_river_and_bridge()
	_spawn_cave()
	_spawn_distant_storm()
	_spawn_player()
	_spawn_companion()
	_spawn_flower()
	_spawn_story_triggers()
	_setup_hud()
	_set_checkpoint_intro()

func _set_checkpoint_intro() -> void:
	match GameManager.last_checkpoint:
		"forest_memory":
			GameManager.set_message("The family memory stays behind you. Follow the tracks deeper into the forest.")
		"flooded_crossing":
			GameManager.set_message("The river has swallowed the old crossing. Find a safe way over.")
		"cave_entrance":
			GameManager.set_message("The tracks lead toward the cave. Something is waiting in the dark.")
		"storm_front":
			GameManager.set_message("The storm is closing in. Keep moving and stay with your companion.")
		_:
			GameManager.set_message("THE LAST PETAL — The forest is quiet. Find the path, and stay close to your companion.")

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
	plane.size = Vector2(520, 800)
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.145, 0.105)
	material.roughness = 1.0
	mesh_instance.material_override = material
	mesh_instance.position.z = -320.0
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(520, 0.5, 800)
	collision.shape = shape
	collision.position = Vector3(0, -0.25, -320.0)
	ground.add_child(collision)
	add_child(ground)

func _spawn_forest() -> void:
	for i in range(tree_count):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(10.0, forest_radius)
		var pos := Vector3(cos(angle) * radius, 0, sin(angle) * radius - 16.0)
		if Vector2(pos.x, pos.z).length() < 7.5:
			continue
		var scale_factor := rng.randf_range(0.75, 1.45)
		var tree := _instantiate_asset("res://tree/Untitled.blend")
		if tree:
			tree.name = "Tree_%02d" % i
			tree.position = pos
			tree.rotation.y = rng.randf_range(0.0, TAU)
			tree.scale = Vector3.ONE * scale_factor
			add_child(tree)
		else:
			_spawn_fallback_tree(pos, scale_factor, i)

func _instantiate_asset(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Could not import Blender asset as a scene: " + path)
		return null
	return packed.instantiate() as Node3D

func _try_spawn_blend(path: String, pos: Vector3, rot: Vector3, scale_value: Vector3, node_name: String) -> Node3D:
	var instance := _instantiate_asset(path)
	if instance == null:
		return null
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
	crown.material_override = leaves
	crown.position.y = 4.5
	root.add_child(crown)
	add_child(root)

func _spawn_river_and_bridge() -> void:
	var river := MeshInstance3D.new()
	river.name = "FloodedRiver"
	var water := PlaneMesh.new()
	water.size = Vector2(110, 10)
	river.mesh = water
	river.position = Vector3(0, 0.08, -33)
	river.set_script(load("res://scripts/flood_controller.gd"))
	add_child(river)
	for i in range(4):
		var log := MeshInstance3D.new()
		log.name = "DriftingLog_%02d" % i
		log.add_to_group("flood_debris")
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.16
		log_mesh.bottom_radius = 0.19
		log_mesh.height = 2.8 + float(i % 2) * 0.7
		log.mesh = log_mesh
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.19, 0.12, 0.075)
		bark.roughness = 0.96
		log.material_override = bark
		log.rotation.z = PI * 0.5
		log.position = Vector3(-38.0 + i * 23.0, 0.16, -2.5 + float(i % 2) * 4.5)
		log.set_meta("drift_phase", float(i) * 1.7)
		river.add_child(log)
	for i in range(12):
		_add_box(Vector3(0, 0.52, -38.0 + i * 0.9), Vector3(3.8, 0.32, 0.82), Color(0.22, 0.16, 0.105), "BridgePlank_%02d" % i, true)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(side * 2.05, 1.05, -33), Vector3(0.18, 1.1, 10.8), Color(0.14, 0.12, 0.09), "BridgeRail", true)
		for i in range(5):
			_add_box(Vector3(side * 2.05, 0.4, -38 + i * 2.1), Vector3(0.22, 1.2, 0.22), Color(0.13, 0.105, 0.08), "BridgePost", true)

func _spawn_cave() -> void:
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.19, 0.20, 0.18)
	rock_material.roughness = 1.0
	for side in [-1.0, 1.0]:
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 5.0
		sphere.height = 8.0
		rock.mesh = sphere
		rock.material_override = rock_material
		rock.position = Vector3(side * 4.0, 3.0, -72)
		rock.scale = Vector3(1.4, 1.0, 1.0)
		add_child(rock)
	var darkness := MeshInstance3D.new()
	var cave := SphereMesh.new()
	cave.radius = 3.1
	cave.height = 5.5
	darkness.mesh = cave
	var dark_material := StandardMaterial3D.new()
	dark_material.albedo_color = Color(0.008, 0.012, 0.014)
	dark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	darkness.material_override = dark_material
	darkness.position = Vector3(0, 2.2, -73)
	darkness.scale = Vector3(1.2, 0.8, 0.45)
	add_child(darkness)

func _spawn_distant_storm() -> void:
	var storm_node := Node3D.new()
	storm_node.name = "DistantTornado"
	storm_node.position = Vector3(25, 0, -100)
	storm_node.set_script(load("res://scripts/storm_controller.gd"))
	add_child(storm_node)

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.add_to_group("player")
	player.position = GameManager.checkpoint_spawn_position()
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
	var mother := CharacterBody3D.new()
	mother.name = "MotherDog"
	mother.position = GameManager.checkpoint_spawn_position() + Vector3(1.8, -0.45, 2.0)
	mother.add_to_group("companion")
	mother.add_to_group("dog_pack_leader")
	_add_dog_collision(mother, 0.36, 0.9)
	var mother_model := _instantiate_asset("res://dogs/Untitled.blend")
	if mother_model:
		mother_model.name = "MotherDogModel"
		mother_model.scale = Vector3.ONE * 0.58
		mother.add_child(mother_model)
	else:
		_add_fallback_dog(mother)
	mother.set_script(load("res://scripts/dog_companion.gd"))
	add_child(mother)
	var puppy_offsets := [
		Vector3(-1.15, 0.0, 1.8),
		Vector3(1.15, 0.0, 1.8),
		Vector3(-1.15, 0.0, 3.5),
		Vector3(1.15, 0.0, 3.5)
	]
	for i in range(puppy_offsets.size()):
		_spawn_puppy(mother, i + 1, puppy_offsets[i])

func _spawn_puppy(mother: CharacterBody3D, puppy_number: int, formation_offset: Vector3) -> void:
	var puppy := CharacterBody3D.new()
	puppy.name = "Puppy_%02d" % puppy_number
	puppy.position = mother.position + formation_offset
	puppy.add_to_group("companion")
	puppy.add_to_group("dog_pack")
	_add_dog_collision(puppy, 0.22, 0.58)
	var puppy_model := _instantiate_asset("res://dogs/Untitled.blend")
	if puppy_model:
		puppy_model.name = "PuppyModel"
		puppy_model.scale = Vector3.ONE * 0.34
		puppy.add_child(puppy_model)
	else:
		_add_fallback_puppy(puppy, puppy_number)
	puppy.set_script(load("res://scripts/dog_pack_member.gd"))
	puppy.set("follow_target", mother)
	puppy.set("formation_offset", formation_offset)
	puppy.set("move_speed", 2.65 + float(puppy_number % 2) * 0.2)
	add_child(puppy)

func _add_dog_collision(dog: CharacterBody3D, radius: float, height: float) -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	collision.shape = capsule
	dog.add_child(collision)

func _add_fallback_puppy(puppy: Node3D, puppy_number: int) -> void:
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.62
	body.mesh = mesh
	var fur := StandardMaterial3D.new()
	var tones := [Color(0.48, 0.34, 0.22), Color(0.62, 0.48, 0.32), Color(0.34, 0.25, 0.19), Color(0.70, 0.58, 0.42)]
	fur.albedo_color = tones[(puppy_number - 1) % tones.size()]
	body.material_override = fur
	body.rotation_degrees.z = 90
	body.position.y = 0.28
	puppy.add_child(body)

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
	var already_collected := bool(GameManager.story_flags.get("flower_found", false))
	bloom.visible = not already_collected
	flower.set("collected", already_collected)
	add_child(flower)
	if not already_collected:
		var flower_asset := _instantiate_asset("res://flower/Untitled.blend")
		if flower_asset:
			flower_asset.position = Vector3(2.6, 0, -5)
			flower_asset.scale = Vector3.ONE * 0.3
			add_child(flower_asset)

func _spawn_story_triggers() -> void:
	_add_story_trigger(Vector3(0, 1.0, -15), Vector3(18, 3, 5), "A family once lived beyond this forest. One morning, the father never returned. The mother and four little ones are waiting.", "forest_memory")
	_add_story_trigger(Vector3(0, 1.0, -29), Vector3(6, 4, 5), "The river has swallowed the old crossing. Find the narrow bridge. The storm is getting closer.", "flooded_crossing")
	_add_story_trigger(Vector3(0, 1.0, -63), Vector3(12, 4, 8), "A cave. The tracks disappear inside. Something has been here before you.", "cave_entrance")
	_add_story_trigger(Vector3(15, 1.0, -91), Vector3(14, 5, 12), "The sky tears open with lightning. Keep moving — the tornado is pulling the trees apart.", "storm_front")

func _add_story_trigger(pos: Vector3, size: Vector3, line: String, checkpoint: String) -> void:
	var trigger := Area3D.new()
	trigger.position = pos
	trigger.set_script(load("res://scripts/story_trigger.gd"))
	trigger.message = line
	trigger.checkpoint = checkpoint
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	trigger.add_child(shape_node)
	add_child(trigger)

func _add_box(pos: Vector3, size: Vector3, tint: Color, node_name: String, solid: bool) -> void:
	var root: Node3D
	if solid:
		root = StaticBody3D.new()
	else:
		root = Node3D.new()
	root.name = node_name
	root.position = pos
	var mesh_node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	mesh_node.material_override = material
	root.add_child(mesh_node)
	if solid:
		var collision := CollisionShape3D.new()
		var collision_shape := BoxShape3D.new()
		collision_shape.size = size
		collision.shape = collision_shape
		root.add_child(collision)
	add_child(root)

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
