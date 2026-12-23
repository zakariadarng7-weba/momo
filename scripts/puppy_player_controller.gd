extends Node
## Temporary direct-control layer for the puppy chapter.
## The puppy mesh remains a procedural blockout until a verified rig is integrated.

@export var camera_pivot: Node3D
@export var walk_speed := 3.5
@export var sprint_speed := 5.2
@export var acceleration := 11.0
@export var mouse_sensitivity := 0.0022
@export var jump_impulse := 3.4

var actor: CharacterBody3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_pitch := -0.10
var stamina := 100.0
var _external_wind_velocity := Vector3.ZERO
var _visual_root: Node3D
var pause_layer: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	actor = get_parent() as CharacterBody3D
	if not is_instance_valid(actor):
		push_error("PuppyPlayerController must be a child of CharacterBody3D.")
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	_visual_root = actor.get_node_or_null("DogVisual") as Node3D
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		actor.rotate_y(-event.relative.x * mouse_sensitivity)
		if is_instance_valid(camera_pivot):
			look_pitch = clampf(look_pitch - event.relative.y * mouse_sensitivity, -0.95, 0.55)
			camera_pivot.rotation.x = look_pitch
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if get_tree().paused or not is_instance_valid(actor):
		return
	if not actor.is_on_floor():
		actor.velocity.y -= gravity * delta
	else:
		actor.velocity.y = minf(actor.velocity.y, 0.0)
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (actor.global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") and stamina > 0.1 and input_vector.length() > 0.1
	stamina = maxf(0.0, stamina - 18.0 * delta) if sprinting else minf(100.0, stamina + 13.0 * delta)
	var target_speed := sprint_speed if sprinting else walk_speed
	var target_velocity := direction * target_speed + _external_wind_velocity
	actor.velocity.x = move_toward(actor.velocity.x, target_velocity.x, acceleration * delta)
	actor.velocity.z = move_toward(actor.velocity.z, target_velocity.z, acceleration * delta)
	if Input.is_action_just_pressed("jump") and actor.is_on_floor():
		actor.velocity.y = jump_impulse
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.8 * delta)
	actor.move_and_slide()
	_update_visual_facing(delta)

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
