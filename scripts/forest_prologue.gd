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
	_spawn_flower()
	_setup_final_reveal_controller()
	_setup_hud()
	if not GameManager.puppy_journey_started.is_connected(_begin_puppy_journey):
		GameManager.puppy_journey_started.connect(_begin_puppy_journey)
	if not GameManager.story_phase_changed.is_connected(_on_story_phase_changed):
		GameManager.story_phase_changed.connect(_on_story_phase_changed)
	_apply_family_story_state()
	if GameManager.story_phase >= GameManager.StoryPhase.PUPPY_JOURNEY:
		_begin_puppy_journey()

func _process(_delta: float) -> void:
	if _family_puppies_revealed or GameManager.story_phase != GameManager.StoryPhase.MOTHER_SEARCH:
		return
	var mother := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(mother):
		return
	var distance_from_home := mother.global_position.distance_to(FAMILY_HOME_POSITION)
	if not _mother_has_left_family_home and distance_from_home >= FAMILY_DEPARTURE_DISTANCE:
		_mother_has_left_family_home = true
	if _mother_has_left_family_home and distance_from_home <= FAMILY_RETURN_VISIBILITY_DISTANCE:
		_reveal_family_puppies()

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
	if current_phase >= GameManager.StoryPhase.MOTHER_SEARCH:
		_apply_family_story_state()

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

func _spawn_forest(): 
