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
	plane.size = Vector2(520, 860)
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.145, 0.105)
	material.roughness = 1.0
	mesh_instance.material_override = material
	mesh_instance.position.z = -350.0
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(520, 0.5, 860)
	collision.shape = shape
	collision.position = Vector3(0, -0.25, -350.0)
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
			_attach_wind_receiver(tree)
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
	_attach_wind_receiver(root)

func _attach_wind_receiver(target: Node3D) -> void:
	var receiver := Node3D.new()
	receiver.name = "WindResponse"
	receiver.set_script(load("res://scripts/wind_reactive_prop.gd"))
	target.add_child(receiver)

func _spawn_river_and_bridge() -> void:
	var river := MeshInstance3D.new()
	river.name = "FloodedRiver"
	var water := PlaneMesh.new()
	water.size = Vector2(110, 10)
	river.mesh = water
	river.position = Vector3(0, 0.08, -33)
	river.set_script(load("res://scripts/flood_controller.gd"))
	add_child(river)
	if GameManager.last_checkpoint in ["flooded_crossing", "cave_entrance", "storm_front"]:
		river.start_flood()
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
	if GameManager.last_checkpoint == "storm_front":
		storm_node.start_storm()

func _spawn_player() -> void:
	# The mother dog is the playable protagonist; the camera follows her rather than a human placeholder.
	var player := CharacterBody3D.new()
	player.name = "MotherDog"
	player.add_to_group("player")
	player.add_to_group("companion")
	player.add_to_group("dog_pack_leader")
	player.add_to_group("wind_reactive")
	player.position = GameManager.checkpoint_spawn_position()
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 0.92
	collision.shape = capsule
	player.add_child(collision)
	_add_fallback_dog(player)

	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position.y = 0.42
	player.add_child(pivot)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0, 0.12, 4.3)
	camera.rotation.y = PI
	camera.fov = 76.0
	pivot.add_child(camera)
	player.set_script(load("res://scripts/player_controller.gd"))
	add_child(player)

func _spawn_companion() -> void:
	var mother := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(mother):
		push_error("THE LAST PETAL: playable mother dog was not created.")
		return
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
	puppy.add_to_group("wind_reactive")
	_add_dog_collision(puppy, 0.22, 0.58)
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

func _add_fallback_dog(dog: Node3D) -> void:
	_build_dog_visual(dog, Color(0.93, 0.92, 0.87), 1.0)

func _add_fallback_puppy(puppy: Node3D, puppy_number: int) -> void:
	var puppy_coats := [
		Color(0.78, 0.66, 0.49),
		Color(0.58, 0.43, 0.30),
		Color(0.40, 0.34, 0.29),
		Color(0.86, 0.79, 0.65)
	]
	_build_dog_visual(puppy, puppy_coats[(puppy_number - 1) % puppy_coats.size()], 0.72)

func _build_dog_visual(actor: Node3D, coat_color: Color, size_scale: float) -> void:
	var visual := Node3D.new()
	visual.name = "DogVisual"
	visual.scale = Vector3.ONE * size_scale
	actor.add_child(visual)

	var coat := StandardMaterial3D.new()
	coat.albedo_color = coat_color
	coat.roughness = 0.88
	var muzzle_material := StandardMaterial3D.new()
	muzzle_material.albedo_color = coat_color.darkened(0.12)
	muzzle_material.roughness = 0.9
	var nose_material := StandardMaterial3D.new()
	nose_material.albedo_color = Color(0.055, 0.045, 0.04)
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.035, 0.025, 0.02)

	var body := MeshInstance3D.new()
	body.name = "Body"
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.245
	body_mesh.height = 0.94
	body.mesh = body_mesh
	body.rotation.x = PI * 0.5
	body.scale = Vector3(1.0, 1.0, 1.28)
	body.position = Vector3(0, 0.02, 0.02)
	body.material_override = coat
	visual.add_child(body)

	var chest := MeshInstance3D.new()
	chest.name = "Chest"
	var chest_mesh := SphereMesh.new()
	chest_mesh.radius = 0.27
	chest_mesh.height = 0.58
	chest.mesh = chest_mesh
	chest.scale = Vector3(0.92, 1.0, 0.9)
	chest.position = Vector3(0, 0.015, -0.30)
	chest.material_override = coat
	visual.add_child(chest)

	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.225
	head_mesh.height = 0.47
	head.mesh = head_mesh
	head.position = Vector3(0, 0.23, -0.56)
	head.material_override = coat
	visual.add_child(head)

	var muzzle := MeshInstance3D.new()
	muzzle.name = "Muzzle"
	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.12
	muzzle_mesh.height = 0.2
	muzzle.mesh = muzzle_mesh
	muzzle.scale = Vector3(0.88, 0.72, 1.35)
	muzzle.position = Vector3(0, 0.12, -0.75)
	muzzle.material_override = muzzle_material
	visual.add_child(muzzle)

	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.055
	nose_mesh.height = 0.08
	nose.mesh = nose_mesh
	nose.position = Vector3(0, 0.14, -0.89)
	nose.material_override = nose_material
	visual.add_child(nose)

	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var ear_mesh := CylinderMesh.new()
		ear_mesh.top_radius = 0.012
		ear_mesh.bottom_radius = 0.09
		ear_mesh.height = 0.28
		ear.mesh = ear_mesh
		ear.position = Vector3(side * 0.14, 0.48, -0.55)
		ear.rotation.z = side * -0.18
		ear.material_override = coat
		visual.add_child(ear)
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.035
		eye_mesh.height = 0.05
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.145, 0.27, -0.735)
		eye.material_override = eye_material
		visual.add_child(eye)

	var leg_positions := {
		"FrontLeftLeg": Vector3(-0.17, -0.20, -0.30),
		"FrontRightLeg": Vector3(0.17, -0.20, -0.30),
		"BackLeftLeg": Vector3(-0.17, -0.20, 0.32),
		"BackRightLeg": Vector3(0.17, -0.20, 0.32)
	}
	for leg_name in leg_positions:
		var leg := MeshInstance3D.new()
		leg.name = leg_name
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.075
		leg_mesh.height = 0.43
		leg.mesh = leg_mesh
		leg.position = leg_positions[leg_name]
		leg.material_override = coat
		visual.add_child(leg)

	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	var tail_mesh := CapsuleMesh.new()
	tail_mesh.radius = 0.055
	tail_mesh.height = 0.43
	tail.mesh = tail_mesh
	tail.position = Vector3(0, 0.19, 0.57)
	tail.rotation.x = 1.95
	tail.material_override = coat
	visual.add_child(tail)

	visual.set_script(load("res://scripts/procedural_dog_motion.gd"))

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
