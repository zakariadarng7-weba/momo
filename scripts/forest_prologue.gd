extends Node3D

@export var tree_count := 42
@export var forest_radius := 48.0
var rng := RandomNumberGenerator.new()
var message_label: Label
var _puppies: Array[CharacterBody3D] = []
@export_range(1, 4, 1) var playable_puppy_number := 1

const FAMILY_HOME_POSITION := Vector3(0.0, 1.1, 7.0)
const FAMILY_RETURN_VISIBILITY_DISTANCE := 28.0
const FAMILY_DEPARTURE_DISTANCE := 45.0
var _family_puppies_revealed := false
var _mother_has_left_family_home := false
var _flower_node: Node3D
var _flower_asset: Node3D
var _final_reveal_controller: Node
var _character_switcher: Node
var _cinematic_director: Node
var _father: CharacterBody3D
var _opening_elapsed := 0.0
var _father_departure_started := false
var _father_scent_clues_created := false
@export_range(15.0, 300.0, 1.0) var father_departure_minimum_opening_seconds := 75.0
@export_range(5.0, 50.0, 1.0) var father_departure_observation_radius := 26.0
const FATHER_DEPARTURE_DESTINATION := Vector3(-5.0, 1.1, -31.0)

func _ready() -> void:
	rng.randomize()
	_setup_environment()
	AudioDirector.start_forest()
	if GameManager.last_checkpoint == "storm_front":
		AudioDirector.enter_storm()
	_setup_ground()
	_try_spawn_blend("res://world/Untitled.blend", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "WorldModel")
	_spawn_forest()
	_spawn_river()
	# The cave and tornado are streamed at their approved later locations, not beside the opening river.
	_spawn_player()
	_spawn_companion()
	_spawn_father()
	_spawn_flower()
	_setup_final_reveal_controller()
	_setup_character_switcher()
	_setup_cinematic_director()
	_setup_hud()
	if not GameManager.puppy_journey_started.is_connected(_begin_puppy_journey):
		GameManager.puppy_journey_started.connect(_begin_puppy_journey)
	if not GameManager.story_phase_changed.is_connected(_on_story_phase_changed):
		GameManager.story_phase_changed.connect(_on_story_phase_changed)
	_apply_family_story_state()
	if GameManager.story_phase >= GameManager.StoryPhase.FATHER_MISSING:
		_activate_father_scent_clues()
	if GameManager.story_phase >= GameManager.StoryPhase.PUPPY_JOURNEY:
		_begin_puppy_journey()

func _process(delta: float) -> void:
	var mother := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(mother):
		return

	var distance_from_home := mother.global_position.distance_to(FAMILY_HOME_POSITION)

	# Let the player experience the family opening before the father leaves.
	# The father then walks out through the forest; the missing/search phases
	# advance only after this authored actor has completed that departure.
	if GameManager.story_phase == GameManager.StoryPhase.FAMILY_OPENING:
		_opening_elapsed += delta
		if not _father_departure_started and _opening_elapsed >= father_departure_minimum_opening_seconds:
			if distance_from_home <= father_departure_observation_radius and is_instance_valid(_father):
				if _father.has_method("begin_departure") and _father.begin_departure(FATHER_DEPARTURE_DESTINATION):
					_father_departure_started = true
					GameManager.set_message("The father is leaving to search for food for his family.")
		return

	if GameManager.story_phase == GameManager.StoryPhase.FATHER_MISSING:
		# Following farther into the forest begins the mother's search.
		if distance_from_home >= FAMILY_DEPARTURE_DISTANCE * 1.75:
			if GameManager.advance_story_phase(GameManager.StoryPhase.MOTHER_SEARCH):
				GameManager.set_message("The father has not returned. The mother begins searching.")
			return

	if _family_puppies_revealed or GameManager.story_phase != GameManager.StoryPhase.MOTHER_SEARCH:
		return
	if not _mother_has_left_family_home and distance_from_home >= FAMILY_DEPARTURE_DISTANCE:
		_mother_has_left_family_home = true
	if _mother_has_left_family_home and distance_from_home <= FAMILY_RETURN_VISIBILITY_DISTANCE:
		_reveal_family_puppies()
		_play_family_reunion_cinematic(mother)

func _setup_cinematic_director() -> void:
	_cinematic_director = Node.new()
	_cinematic_director.name = "CinematicDirector"
	_cinematic_director.set_script(load("res://scripts/cinematic_director.gd"))
	add_child(_cinematic_director)

func _play_family_reunion_cinematic(mother: Node3D) -> void:
	if not is_instance_valid(_cinematic_director) or not is_instance_valid(mother):
		return
	var focus_point := Vector3.ZERO
	var visible_count := 0
	for puppy in _puppies:
		if not is_instance_valid(puppy):
			continue
		focus_point += puppy.global_position
		visible_count += 1
	if visible_count == 0:
		return
	focus_point /= float(visible_count)
	await _cinematic_director.play_environmental_beat(mother, focus_point, 1.9)

func _setup_character_switcher() -> void:
	_character_switcher = Node.new()
	_character_switcher.name = "CharacterSwitching"
	_character_switcher.set_script(load("res://scripts/character_switching.gd"))
	add_child(_character_switcher)

func _setup_final_reveal_controller() -> void:
	_final_reveal_controller = Node.new()
	_final_reveal_controller.name = "FinalRevealSequence"
	_final_reveal_controller.set_script(load("res://scripts/final_reveal_sequence.gd"))
	_final_reveal_controller.set("flower_progress_node", _flower_node)
	add_child(_final_reveal_controller)

## Connect the authored final-location arrival trigger to this method.
## It must only fire when the witness puppy reaches the scene too late.
func notify_puppy_arrived_too_late() -> void:
	if is_instance_valid(_final_reveal_controller) and _final_reveal_controller.has_method("notify_puppy_arrived_too_late"):
		_final_reveal_controller.notify_puppy_arrived_too_late()

func _on_story_phase_changed(_previous_phase: int, current_phase: int) -> void:
	if current_phase >= GameManager.StoryPhase.FATHER_MISSING:
		_activate_father_scent_clues()
	if current_phase >= GameManager.StoryPhase.MOTHER_SEARCH:
		_apply_family_story_state()

## The father's departure route becomes a discoverable scent trail only after
## he has left. These are reusable gameplay clues, not additional story events.
func _activate_father_scent_clues() -> void:
	if _father_scent_clues_created:
		return
	var marker_scene := load("res://scenes/interactables/scent_marker.tscn") as PackedScene
	if marker_scene == null:
		push_warning("THE LAST PETAL: scent marker scene could not be loaded.")
		return
	_father_scent_clues_created = true
	var clue_positions := [
		Vector3(-2.4, 0.06, -7.5),
		Vector3(-3.3, 0.06, -18.5),
		Vector3(-4.4, 0.06, -28.5)
	]
	var clue_names := ["A familiar scent", "The scent continues", "A fading trail"]
	var clue_hints := [
		"You recognize the father's scent among the leaves.",
		"The father's scent leads farther into the forest.",
		"The scent grows faint near the place where he disappeared."
	]
	for index in range(clue_positions.size()):
		var marker := marker_scene.instantiate() as Node3D
		if not is_instance_valid(marker):
			continue
		marker.name = "FatherScentClue_%02d" % (index + 1)
		marker.set("clue_name", clue_names[index])
		marker.set("clue_hint", clue_hints[index])
		marker.set("available_at_start", true)
		marker.position = clue_positions[index]
		add_child(marker)
	GameManager.set_message("A familiar scent lingers along the path the father took.")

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
	plane.size = Vector2(760, 1500)
	mesh_instance.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.145, 0.105)
	material.roughness = 1.0
	mesh_instance.material_override = material
	mesh_instance.position.z = -690.0
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(760, 0.5, 1500)
	collision.shape = shape
	collision.position = Vector3(0, -0.25, -690.0)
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
			# Keep the supplied Blender model as the visible asset, but give the
			# trunk a stable physics body so the player cannot walk through it.
			var tree_root := StaticBody3D.new()
			tree_root.name = "Tree_%02d" % i
			tree_root.position = pos
			tree_root.rotation.y = rng.randf_range(0.0, TAU)
			tree_root.scale = Vector3.ONE * scale_factor
			var trunk_collision := CollisionShape3D.new()
			var trunk_shape := CapsuleShape3D.new()
			trunk_shape.radius = 0.38
			trunk_shape.height = 4.8
			trunk_collision.shape = trunk_shape
			trunk_collision.position.y = 2.4
			tree_root.add_child(trunk_collision)
			tree.name = "TreeVisual_OriginalModule"
			tree.position = Vector3.ZERO
			tree_root.add_child(tree)
			add_child(tree_root)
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
	var root := StaticBody3D.new()
	root.name = "FallbackTree_%02d" % index
	root.position = pos
	root.scale = Vector3.ONE * scale_factor
	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CapsuleShape3D.new()
	trunk_shape.radius = 0.42
	trunk_shape.height = 4.2
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 2.1
	root.add_child(trunk_collision)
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
	_attach_wind_receiver(crown)

func _attach_wind_receiver(target: Node3D) -> void:
	var receiver := Node3D.new()
	receiver.name = "WindResponse"
	receiver.set_script(load("res://scripts/wind_reactive_prop.gd"))
	target.add_child(receiver)

func _spawn_river() -> void:
	var river := MeshInstance3D.new()
	river.name = "FloodedRiver"
	var water := PlaneMesh.new()
	water.size = Vector2(110, 10)
	river.mesh = water
	river.position = Vector3(0, 0.08, -292)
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

func _spawn_player() -> void:
	# The mother dog is the playable protagonist; the camera follows her rather than a human placeholder.
	var player := CharacterBody3D.new()
	player.name = "MotherDog"
	player.add_to_group("player")
	player.add_to_group("playable_mother")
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

## Spawn a separate father actor. The supplied dog model is reused as the
## visual base, with a warm sable tint so he is distinguishable from the white
## mother. The tint/blockout remains provisional until the final father rig is
## imported and approved.
func _spawn_father() -> void:
	_father = CharacterBody3D.new()
	_father.name = "FatherDog"
	_father.add_to_group("wind_reactive")
	_add_dog_collision(_father, 0.34, 0.92)
	_add_dog_model_or_fallback(_father, Color(0.34, 0.23, 0.16), 1.0)
	_apply_father_visual_identity(_father)
	_father.set_script(load("res://scripts/father_dog.gd"))
	_father.position = Vector3(-2.0, 1.1, 6.4)
	add_child(_father)
	_father_departure_started = GameManager.story_phase >= GameManager.StoryPhase.FATHER_MISSING
	if _father_departure_started:
		_father.visible = false
		_father.collision_layer = 0
		_father.collision_mask = 0
	else:
		_father.connect("departure_completed", Callable(self, "_on_father_departure_completed"))

func _apply_father_visual_identity(actor: Node) -> void:
	var sable_overlay := StandardMaterial3D.new()
	sable_overlay.albedo_color = Color(0.48, 0.31, 0.19, 0.30)
	sable_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sable_overlay.roughness = 0.92
	_apply_material_overlay_recursive(actor, sable_overlay)

func _apply_material_overlay_recursive(node: Node, overlay: Material) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_overlay = overlay
	for child in node.get_children():
		_apply_material_overlay_recursive(child, overlay)

func _on_father_departure_completed() -> void:
	if GameManager.story_phase != GameManager.StoryPhase.FAMILY_OPENING:
		return
	# The father leaves to search for food and disappears from the family's
	# view. His fate is intentionally not revealed here; the original story
	# source does not confirm an abduction or explain what happened to him.
	if is_instance_valid(_father):
		_father.visible = false
		_father.collision_layer = 0
		_father.collision_mask = 0
		_father.set_physics_process(false)
	if GameManager.advance_story_phase(GameManager.StoryPhase.FATHER_MISSING):
		GameManager.set_message("The father left to search for food. He has not returned.")
func _spawn_puppy(mother: CharacterBody3D, puppy_number: int, formation_offset: Vector3) -> void:
	var puppy := CharacterBody3D.new()
	puppy.name = "Puppy_%02d" % puppy_number
	var family_anchor := FAMILY_HOME_POSITION + formation_offset
	puppy.position = mother.position + formation_offset if GameManager.story_phase < GameManager.StoryPhase.MOTHER_SEARCH else family_anchor
	puppy.add_to_group("companion")
	puppy.add_to_group("dog_pack")
	puppy.add_to_group("wind_reactive")
	_add_dog_collision(puppy, 0.22, 0.58)
	_add_fallback_puppy(puppy, puppy_number)
	puppy.set_script(load("res://scripts/dog_pack_member.gd"))
	puppy.set("follow_target", mother if GameManager.story_phase < GameManager.StoryPhase.MOTHER_SEARCH else null)
	puppy.set("formation_offset", formation_offset)
	puppy.set("move_speed", 2.65 + float(puppy_number % 2) * 0.2)
	add_child(puppy)
	_puppies.append(puppy)
	if GameManager.story_phase >= GameManager.StoryPhase.MOTHER_SEARCH:
		if puppy.has_method("stay_at_family_location"):
			puppy.stay_at_family_location(family_anchor)
		puppy.visible = false
		puppy.collision_layer = 0
		puppy.collision_mask = 0

## Lock all four puppies to their original home once the mother leaves to search.
## They are hidden during the long journey and revealed only as she returns.
func _apply_family_story_state() -> void:
	if GameManager.story_phase < GameManager.StoryPhase.MOTHER_SEARCH:
		return
	var mother := get_tree().get_first_node_in_group("player") as Node3D
	var reveal_now := GameManager.story_phase >= GameManager.StoryPhase.PUPPY_JOURNEY
	if is_instance_valid(mother):
		var distance_from_home := mother.global_position.distance_to(FAMILY_HOME_POSITION)
		if distance_from_home >= FAMILY_DEPARTURE_DISTANCE:
			_mother_has_left_family_home = true
		reveal_now = reveal_now or (_mother_has_left_family_home and distance_from_home <= FAMILY_RETURN_VISIBILITY_DISTANCE)
	for i in range(_puppies.size()):
		var puppy := _puppies[i]
		if not is_instance_valid(puppy):
			continue
		var offsets := [
			Vector3(-1.15, 0.0, 1.8),
			Vector3(1.15, 0.0, 1.8),
			Vector3(-1.15, 0.0, 3.5),
			Vector3(1.15, 0.0, 3.5)
		]
		var anchor := FAMILY_HOME_POSITION + offsets[i]
		if puppy.has_method("stay_at_family_location"):
			puppy.stay_at_family_location(anchor)
		if reveal_now:
			_reveal_family_puppies()
		else:
			puppy.visible = false
			puppy.collision_layer = 0
			puppy.collision_mask = 0

func _reveal_family_puppies() -> void:
	_family_puppies_revealed = true
	for puppy in _puppies:
		if not is_instance_valid(puppy):
			continue
		puppy.visible = true
		puppy.collision_layer = 1
		puppy.collision_mask = 1

## Called by the authored capture sequence after the gang has taken the mother.
## The phase gate prevents the puppy chapter/countdown from starting early.
func begin_puppy_journey_after_capture(puppy_number: int) -> bool:
	if GameManager.story_phase != GameManager.StoryPhase.MOTHER_SEARCH:
		push_warning("THE LAST PETAL: capture handoff requires the mother-search chapter.")
		return false
	if puppy_number < 1 or puppy_number > 4:
		push_warning("THE LAST PETAL: witness puppy number must be between one and four.")
		return false
	if _puppies.size() != 4:
		push_warning("THE LAST PETAL: capture handoff requires all four family puppies.")
		return false

	# Validate the complete family cast before changing the story phase. This
	# prevents a partial spawn or a mismatched index from silently selecting a
	# different puppy and breaking the authored witness handoff.
	for index in range(_puppies.size()):
		var family_puppy := _puppies[index]
		var expected_name := "Puppy_%02d" % (index + 1)
		if not is_instance_valid(family_puppy) or family_puppy.name != expected_name:
			push_warning("THE LAST PETAL: family puppy roster is incomplete or out of order.")
			return false

	var selected_index := puppy_number - 1
	var selected_puppy := _puppies[selected_index]
	if selected_puppy.has_node("PuppyPlayerController"):
		push_warning("THE LAST PETAL: selected witness puppy already has a player controller.")
		return false
	playable_puppy_number = puppy_number
	GameManager.witness_puppy_number = puppy_number
	return GameManager.advance_story_phase(GameManager.StoryPhase.PUPPY_JOURNEY)

func _begin_puppy_journey() -> void:
	if not is_instance_valid(_character_switcher):
		push_warning("THE LAST PETAL: reusable CharacterSwitching module is unavailable.")
		return
	if _puppies.size() != 4:
		push_warning("THE LAST PETAL: puppy handoff requires all four family puppies.")
		return
	playable_puppy_number = clampi(GameManager.witness_puppy_number, 1, 4)
	var index := playable_puppy_number - 1
	var puppy := _puppies[index]
	if not is_instance_valid(puppy) or puppy.has_node("PuppyPlayerController"):
		return
	_reveal_family_puppies()
	if not _character_switcher.start_handoff(
		get_tree().get_first_node_in_group("player") as CharacterBody3D,
		puppy,
		_puppies,
		_flower_node,
		_flower_asset,
		_final_reveal_controller
	):
		push_warning("THE LAST PETAL: CharacterSwitching rejected an invalid or duplicate handoff.")


func _add_dog_collision(dog: CharacterBody3D, radius: float, height: float) -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	collision.shape = capsule
	dog.add_child(collision)

func _add_fallback_dog(dog: Node3D) -> void:
	_add_dog_model_or_fallback(dog, Color(0.93, 0.92, 0.87), 1.0)

func _add_fallback_puppy(puppy: Node3D, puppy_number: int) -> void:
	var puppy_coats := [
		Color(0.78, 0.66, 0.49),
		Color(0.58, 0.43, 0.30),
		Color(0.40, 0.34, 0.29),
		Color(0.86, 0.79, 0.65)
	]
	_add_dog_model_or_fallback(puppy, puppy_coats[(puppy_number - 1) % puppy_coats.size()], 0.72)

## Prefer the authored Blender dog asset. The procedural geometry is retained
## only as a safe fallback when Godot cannot import the .blend scene.
func _add_dog_model_or_fallback(actor: Node3D, coat_color: Color, size_scale: float) -> void:
	var dog_visual := _instantiate_asset("res://dogs/Untitled.blend")
	if is_instance_valid(dog_visual):
		dog_visual.name = "DogVisual"
		dog_visual.scale *= size_scale
		actor.add_child(dog_visual)
		# Preserve any authored AnimationPlayer/AnimationTree. Use the old
		# procedural gait only when this asset exposes its expected pivot names.
		var has_authored_animation := dog_visual.find_child("AnimationPlayer", true, false) != null or dog_visual.find_child("AnimationTree", true, false) != null
		var has_blockout_pivots := dog_visual.get_node_or_null("FrontLeftLeg") != null and dog_visual.get_node_or_null("Head") != null
		if has_authored_animation and actor.name != "FatherDog" and dog_visual.get_script() == null:
			if dog_visual.find_child("AnimationPlayer", true, false) != null:
				dog_visual.set_script(load("res://scripts/imported_dog_animation.gd"))
		elif not has_authored_animation and has_blockout_pivots and dog_visual.get_script() == null:
			dog_visual.set_script(load("res://scripts/procedural_dog_motion.gd"))
		return
	push_warning("THE LAST PETAL: dogs/Untitled.blend could not be imported; using the procedural dog fallback.")
	_build_dog_visual(actor, coat_color, size_scale)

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
		ear.name = "EarLeft" if side < 0.0 else "EarRight"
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
		eye.name = "EyeLeft" if side < 0.0 else "EyeRight"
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
		# A joint pivot gives the temporary gait a shoulder/hip rotation point
		# instead of rotating the capsule around its geometric centre.
		var leg_pivot := Node3D.new()
		leg_pivot.name = leg_name
		leg_pivot.position = leg_positions[leg_name]
		visual.add_child(leg_pivot)
		var leg := MeshInstance3D.new()
		leg.name = "LegMesh"
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.075
		leg_mesh.height = 0.43
		leg.mesh = leg_mesh
		leg.position.y = -0.18
		leg.material_override = coat
		leg_pivot.add_child(leg)

	var tail_pivot := Node3D.new()
	tail_pivot.name = "Tail"
	tail_pivot.position = Vector3(0, 0.19, 0.43)
	tail_pivot.rotation.x = 1.95
	visual.add_child(tail_pivot)
	var tail := MeshInstance3D.new()
	tail.name = "TailMesh"
	var tail_mesh := CapsuleMesh.new()
	tail_mesh.radius = 0.055
	tail_mesh.height = 0.43
	tail.mesh = tail_mesh
	tail.position.z = 0.16
	tail.material_override = coat
	tail_pivot.add_child(tail)

	visual.set_script(load("res://scripts/procedural_dog_motion.gd"))

func _spawn_flower() -> void:
	var flower := StaticBody3D.new()
	flower.name = "FirstFlower"
	flower.position = Vector3(2.6, 0.0, -5.0)
	flower.visible = false
	_flower_node = flower

	# Keep the existing Blender flower as the single visual source. The script
	# adds a twelve-petal rig only when twelve clearly named authored petals
	# cannot be found in the imported model.
	_flower_asset = _instantiate_asset("res://flower/Untitled.blend")
	if is_instance_valid(_flower_asset):
		_flower_asset.name = "FlowerBlenderModel"
		_flower_asset.position = Vector3.ZERO
		_flower_asset.scale = Vector3.ONE * 0.3
		flower.add_child(_flower_asset)
	else:
		push_warning("THE LAST PETAL: flower/Untitled.blend could not be imported; using the temporary fallback flower.")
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
		var bloom_material := StandardMaterial3D.new()
		bloom_material.albedo_color = Color(0.88, 0.72, 0.48)
		bloom_material.emission_enabled = true
		bloom_material.emission = Color(0.55, 0.29, 0.10)
		bloom_material.emission_energy_multiplier = 0.35
		bloom.material_override = bloom_material
		bloom.position.y = 0.76
		flower.add_child(bloom)

	flower.set_script(load("res://scripts/flower_progress.gd"))
	add_child(flower)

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
	layer.name = "StoryMessageHUD"
	layer.layer = 4
	add_child(layer)
	var message_panel := PanelContainer.new()
	message_panel.name = "StoryMessagePanel"
	message_panel.anchor_left = 0.20
	message_panel.anchor_right = 0.80
	message_panel.anchor_top = 0.72
	message_panel.anchor_bottom = 0.81
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.027, 0.031, 0.78)
	panel_style.border_color = Color(0.72, 0.66, 0.48, 0.55)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 6.0
	panel_style.content_margin_bottom = 6.0
	message_panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(message_panel)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_color_override("font_color", Color(0.94, 0.91, 0.82))
	message_panel.add_child(message_label)
	GameManager.story_message_changed.connect(_on_story_message_changed)
	_on_story_message_changed(GameManager.current_message)

func _on_story_message_changed(message: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = message