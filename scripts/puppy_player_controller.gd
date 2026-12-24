extends Node
## Temporary direct-control layer for the puppy chapter.
## The puppy mesh remains a procedural blockout until a verified rig is integrated.

@export var camera_pivot: Node3D
@export var walk_speed := 3.5
@export var sprint_speed := 5.2
@export var acceleration := 11.0
@export var mouse_sensitivity := 0.0022
@export var jump_impulse := 3.4
@export var max_wind_drift_speed := 6.0

var actor: CharacterBody3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_pitch := -0.10
var stamina := 100.0
var _external_wind_velocity := Vector3.ZERO
var _wind_camera_shake := 0.0
var _visual_root: Node3D
var _collision_shape: CollisionShape3D
var _standing_capsule_height := 0.58
var _standing_collision_position := Vector3.ZERO
const SNEAK_CAPSULE_HEIGHT := 0.46
var pause_layer: CanvasLayer
var is_swimming := false
var _water_surface: Node3D
var _action_timer := 0.0
var control_active := false
var is_sneaking := false
var _interaction_controller: Node
var _camera_controller: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	actor = get_parent() as CharacterBody3D
	if not is_instance_valid(actor):
		push_error("PuppyPlayerController must be a child of CharacterBody3D.")
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	_visual_root = actor.get_node_or_null("DogVisual") as Node3D
	_collision_shape = actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if is_instance_valid(_collision_shape) and _collision_shape.shape is CapsuleShape3D:
		_standing_capsule_height = (_collision_shape.shape as CapsuleShape3D).height
		_standing_collision_position = _collision_shape.position
	_setup_camera_controller()
	_setup_interaction_controller()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _setup_camera_controller() -> void:
	if not is_instance_valid(camera_pivot):
		push_error("PuppyPlayerController requires a valid camera_pivot before camera setup.")
		return
	_camera_controller = Node.new()
	_camera_controller.name = "CameraController"
	_camera_controller.set_script(load("res://scripts/camera_controller.gd"))
	_camera_controller.set("actor", actor)
	_camera_controller.set("camera_pivot", camera_pivot)
	_camera_controller.set("mouse_sensitivity", mouse_sensitivity)
	_camera_controller.set("minimum_pitch", -0.95)
	_camera_controller.set("maximum_pitch", 0.55)
	_camera_controller.set("look_pitch", look_pitch)
	_camera_controller.set("active", false)
	camera_pivot.add_child(_camera_controller)

func _setup_interaction_controller() -> void:
	var view_camera: Camera3D
	if is_instance_valid(camera_pivot):
		view_camera = camera_pivot.get_node_or_null("PuppyCamera") as Camera3D
	if not is_instance_valid(view_camera):
		push_warning("Puppy interaction controller has no active view camera.")
		return
	_interaction_controller = Node.new()
	_interaction_controller.name = "InteractionController"
	_interaction_controller.set_script(load("res://scripts/interaction_controller.gd"))
	_interaction_controller.set("actor", actor)
	_interaction_controller.set("view_camera", view_camera)
	add_child(_interaction_controller)

func set_control_active(active: bool) -> void:
	control_active = active
	if not active:
		_set_sneaking(false)
	if is_instance_valid(_camera_controller):
		_camera_controller.set_active(active)

func _process(delta: float) -> void:
	if not control_active:
		return
	_wind_camera_shake = move_toward(_wind_camera_shake, 0.0, delta * 0.9)
	if is_instance_valid(camera_pivot):
		var shake := sin(float(Time.get_ticks_msec()) * 0.035) * _wind_camera_shake
		camera_pivot.rotation.z = lerpf(camera_pivot.rotation.z, shake, minf(delta * 7.0, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if not control_active:
		return
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("dog_sniff") and not get_tree().paused:
		_sniff_for_clues()
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("interact") and not get_tree().paused:
		if is_instance_valid(_interaction_controller):
			var target := _interaction_controller.get_target() as Node
			_interaction_controller.interact_with(target)
		get_viewport().set_input_as_handled()
		return

func _physics_process(delta: float) -> void:
	if not control_active or get_tree().paused or not is_instance_valid(actor):
		return
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
		if _action_timer <= 0.0 and is_instance_valid(_visual_root) and _visual_root.has_method("clear_action_pose"):
			_visual_root.clear_action_pose()
	if is_swimming and is_instance_valid(_water_surface):
		_process_swimming(delta)
		return
	if is_swimming and not is_instance_valid(_water_surface):
		is_swimming = false
	if not actor.is_on_floor():
		actor.velocity.y -= gravity * delta
	else:
		actor.velocity.y = minf(actor.velocity.y, 0.0)
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (actor.global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var sneak_requested := Input.is_action_pressed("sneak")
	_set_sneaking(sneak_requested)
	var sprinting := not is_sneaking and Input.is_action_pressed("sprint") and stamina > 0.1 and input_vector.length() > 0.1
	stamina = maxf(0.0, stamina - 18.0 * delta) if sprinting else minf(100.0, stamina + 13.0 * delta)
	var target_speed := 1.65 if is_sneaking else (sprint_speed if sprinting else walk_speed)
	var target_velocity := direction * target_speed + _external_wind_velocity
	actor.velocity.x = move_toward(actor.velocity.x, target_velocity.x, acceleration * delta)
	actor.velocity.z = move_toward(actor.velocity.z, target_velocity.z, acceleration * delta)
	if not is_sneaking and Input.is_action_just_pressed("jump") and actor.is_on_floor():
		actor.velocity.y = jump_impulse
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.8 * delta)
	actor.move_and_slide()
	_update_visual_facing(delta)


## Low-profile movement reduces the puppy's visibility to configured observers.
## Cover volumes additionally mark the puppy as fully concealed while sneaking.
func _set_sneaking(active: bool) -> void:
	if is_sneaking == active or not is_instance_valid(actor):
		return
	is_sneaking = active
	if active:
		actor.add_to_group("puppy_sneaking")
	else:
		actor.remove_from_group("puppy_sneaking")
		actor.remove_from_group("puppy_hidden")
	if is_instance_valid(_collision_shape) and _collision_shape.shape is CapsuleShape3D:
		var capsule := _collision_shape.shape as CapsuleShape3D
		if active:
			capsule.height = maxf(capsule.radius * 2.0, minf(_standing_capsule_height, SNEAK_CAPSULE_HEIGHT))
			# Keep the capsule's feet at the same world height while lowering its head.
			_collision_shape.position = _standing_collision_position + Vector3.DOWN * ((_standing_capsule_height - capsule.height) * 0.5)
		else:
			capsule.height = _standing_capsule_height
			_collision_shape.position = _standing_collision_position
	if is_instance_valid(camera_pivot):
		camera_pivot.position.y = 0.25 if active else 0.38

func set_water_state(active: bool, water_surface: Node3D) -> void:
	if not is_instance_valid(actor):
		return
	if active:
		_set_sneaking(false)
		is_swimming = true
		_water_surface = water_surface
		actor.add_to_group("swimming")
	elif _water_surface == water_surface:
		clear_water_state(water_surface)


## Ignore exit callbacks from an older water volume if another volume is now active.
func clear_water_state(water_surface: Node3D) -> void:
	if not is_instance_valid(actor) or _water_surface != water_surface:
		return
	is_swimming = false
	_water_surface = null
	actor.remove_from_group("swimming")

func _process_swimming(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (actor.global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var current := Vector3.ZERO
	if _water_surface.has_method("get_current_at"):
		current = _water_surface.get_current_at(actor.global_position)
	var target_horizontal := direction * walk_speed * 0.62 + current + _external_wind_velocity
	actor.velocity.x = move_toward(actor.velocity.x, target_horizontal.x, acceleration * 0.55 * delta)
	actor.velocity.z = move_toward(actor.velocity.z, target_horizontal.z, acceleration * 0.55 * delta)
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 1.8 * delta)
	var vertical_input := 0.0
	if Input.is_key_pressed(KEY_SPACE):
		vertical_input += 1.0
	if Input.is_key_pressed(KEY_CTRL):
		vertical_input -= 1.0
	var surface_height := actor.global_position.y
	if _water_surface.has_method("get_surface_height"):
		surface_height = _water_surface.get_surface_height()
	var target_depth := surface_height + 0.05 + vertical_input * 0.55
	actor.velocity.y = move_toward(actor.velocity.y, (target_depth - actor.global_position.y) * 2.8, 5.0 * delta)
	actor.move_and_slide()
	_update_visual_facing(delta)

func _sniff_for_clues() -> void:
	if not is_instance_valid(actor):
		return
	if is_instance_valid(_visual_root) and _visual_root.has_method("play_action_pose"):
		_visual_root.play_action_pose("sniff", 1.8)
	_action_timer = 1.8
	var nearest_clue: Node3D
	var clue_distance := 99999.0
	for group_name in ["scent_marker", "scent_clue", "scent_trail"]:
		for clue in get_tree().get_nodes_in_group(group_name):
			if clue is Node3D:
				var distance := actor.global_position.distance_to(clue.global_position)
				if distance < clue_distance:
					clue_distance = distance
					nearest_clue = clue
	if is_instance_valid(nearest_clue) and clue_distance <= 24.0:
		var local_direction := actor.global_transform.basis.inverse() * (nearest_clue.global_position - actor.global_position).normalized()
		var direction_text := _scent_direction_text(local_direction)
		if nearest_clue.has_method("reveal_scent"):
			nearest_clue.reveal_scent(actor)
		var clue_hint := str(nearest_clue.get_scent_hint()) if nearest_clue.has_method("get_scent_hint") else "You catch a scent"
		GameManager.set_message("%s %s, about %.0f metres away." % [clue_hint, direction_text, clue_distance])
	else:
		GameManager.set_message("You search the air, but there is no authored scent trail nearby yet.")

## Use both axes so a clue behind and to the side is not described as straight ahead.
func _scent_direction_text(local_direction: Vector3) -> String:
	var forward := -local_direction.z
	var lateral := local_direction.x
	if absf(forward) < 0.38:
		return "to your left" if lateral < 0.0 else "to your right"
	var heading := "ahead" if forward > 0.0 else "behind"
	if absf(lateral) >= 0.38:
		heading += " and to your left" if lateral < 0.0 else " and to your right"
	return heading

func _update_visual_facing(delta: float) -> void:
	if not is_instance_valid(_visual_root):
		return
	var horizontal_velocity := Vector2(actor.velocity.x, actor.velocity.z)
	if horizontal_velocity.length_squared() < 0.025:
		return
	var desired_yaw := atan2(-actor.velocity.x, -actor.velocity.z) - actor.rotation.y
	_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, desired_yaw, minf(9.0 * delta, 1.0))

func apply_wind_force(force: Vector3, delta: float) -> void:
	_external_wind_velocity += force * delta
	_wind_camera_shake = maxf(_wind_camera_shake, clampf(force.length() * 0.0018, 0.0, 0.055))
	var horizontal := Vector2(_external_wind_velocity.x, _external_wind_velocity.z)
	if horizontal.length() > max_wind_drift_speed:
		horizontal = horizontal.normalized() * max_wind_drift_speed
	_external_wind_velocity.x = horizontal.x
	_external_wind_velocity.z = horizontal.y
	_external_wind_velocity.y = clampf(_external_wind_velocity.y, -1.5, 1.5)

func _pause_game() -> void:
	if pause_layer != null:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_layer = CanvasLayer.new()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.layer = 20
	get_tree().root.add_child(pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.02, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(shade)
	var panel := VBoxContainer.new()
	panel.anchor_left = 0.35
	panel.anchor_right = 0.65
	panel.anchor_top = 0.34
	panel.anchor_bottom = 0.68
	panel.add_theme_constant_override("separation", 14)
	shade.add_child(panel)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	panel.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "RESUME"
	resume_button.custom_minimum_size = Vector2(260, 48)
	resume_button.pressed.connect(_resume_game)
	panel.add_child(resume_button)
	var save_button := Button.new()
	save_button.text = "SAVE PROGRESS"
	save_button.custom_minimum_size = Vector2(260, 48)
	save_button.pressed.connect(func():
		GameManager.save_game()
		GameManager.set_message("Progress saved.")
	)
	panel.add_child(save_button)
	var menu_button := Button.new()
	menu_button.text = "MAIN MENU"
	menu_button.custom_minimum_size = Vector2(260, 48)
	menu_button.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	panel.add_child(menu_button)

func _resume_game() -> void:
	if pause_layer != null:
		pause_layer.queue_free()
		pause_layer = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func get_stamina_ratio() -> float:
	return stamina / 100.0
