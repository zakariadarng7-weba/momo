extends CharacterBody3D

@export var walk_speed := 4.2
@export var sprint_speed := 6.8
@export var acceleration := 13.0
@export var mouse_sensitivity := 0.0022
@export var jump_impulse := 4.1
@export var maximum_stamina := 100.0
@export var stamina_drain_rate := 22.0
@export var stamina_recovery_rate := 15.0
@export var max_wind_drift_speed := 7.0
@onready var pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_pitch := -0.12
var pause_layer: CanvasLayer
var stamina_bar: ProgressBar
var interaction_prompt: PanelContainer
var interaction_text: Label
var controls_panel: PanelContainer
var action_bar: PanelContainer
var _ui_cursor_mode := false
var _current_dog_action := ""
var _dog_action_timer := 0.0
var is_swimming := false
var _water_surface: Node3D
var _external_wind_velocity := Vector3.ZERO
var _wind_camera_shake := 0.0
var stamina := 100.0
var _interaction_controller: Node
var _camera_controller: Node
@onready var visual_root: Node3D = get_node_or_null("DogVisual")

func _ready() -> void:
	add_to_group("wind_reactive")
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.current = true
	_setup_camera_controller()
	_setup_interaction_controller()
	_create_stamina_hud()

func set_control_enabled(enabled: bool) -> void:
	set_process(enabled)
	set_physics_process(enabled)
	set_process_unhandled_input(enabled)
	if is_instance_valid(_camera_controller):
		_camera_controller.set_active(enabled)
	if is_instance_valid(camera) and not enabled:
		camera.current = false
	if enabled and is_instance_valid(camera):
		camera.current = true
	var gameplay_hud := get_node_or_null("GameplayHUD") as CanvasLayer
	if is_instance_valid(gameplay_hud):
		gameplay_hud.visible = enabled

func _process(delta: float) -> void:
	_wind_camera_shake = move_toward(_wind_camera_shake, 0.0, delta * 0.9)
	if is_instance_valid(pivot):
		var shake := sin(float(Time.get_ticks_msec()) * 0.035) * _wind_camera_shake
		pivot.rotation.z = lerpf(pivot.rotation.z, shake, minf(delta * 7.0, 1.0))
	if is_instance_valid(stamina_bar):
		stamina_bar.value = get_stamina_ratio() * 100.0
	_update_interaction_prompt()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if is_instance_valid(controls_panel):
			controls_panel.visible = not controls_panel.visible
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode == KEY_F2 and event.pressed and not event.echo:
		_ui_cursor_mode = not _ui_cursor_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _ui_cursor_mode else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	var action_bindings := {"dog_bark": "bark", "dog_drink": "drink", "dog_play": "play", "dog_sniff": "sniff", "dog_sit": "sit"}
	for input_action in action_bindings:
		if event.is_action_pressed(input_action) and not get_tree().paused:
			_perform_dog_action(str(action_bindings[input_action]))
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("interact") and not get_tree().paused:
		_interact()

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if _current_dog_action != "":
		_dog_action_timer = maxf(0.0, _dog_action_timer - delta)
		if _dog_action_timer <= 0.0:
			_clear_dog_action_pose()
		elif Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.12:
			_clear_dog_action_pose()
	if _current_dog_action == "sit" and not is_swimming:
		if not is_on_floor():
			velocity.y -= gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		move_and_slide()
		return
	if is_swimming and is_instance_valid(_water_surface):
		_process_swimming(delta)
		return
	if is_swimming and not is_instance_valid(_water_surface):
		is_swimming = false
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") and stamina > 0.1
	if sprinting:
		stamina = maxf(0.0, stamina - stamina_drain_rate * delta)
	else:
		stamina = minf(maximum_stamina, stamina + stamina_recovery_rate * delta)
	var target_speed := sprint_speed if sprinting else walk_speed
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_impulse
	var target_velocity := direction * target_speed + _external_wind_velocity
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 2.8 * delta)
	move_and_slide()
	_update_visual_facing(delta)

func set_water_state(active: bool, water_surface: Node3D) -> void:
	if active:
		is_swimming = true
		_water_surface = water_surface
		add_to_group("swimming")
	elif _water_surface == water_surface:
		clear_water_state(water_surface)


## Ignore exit callbacks from a water volume that no longer owns this swim state.
func clear_water_state(water_surface: Node3D) -> void:
	if _water_surface != water_surface:
		return
	is_swimming = false
	_water_surface = null
	remove_from_group("swimming")


func _process_swimming(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	var current := Vector3.ZERO
	if _water_surface.has_method("get_current_at"):
		current = _water_surface.get_current_at(global_position)
	var target_horizontal := direction * walk_speed * 0.62 + current + _external_wind_velocity
	velocity.x = move_toward(velocity.x, target_horizontal.x, acceleration * 0.55 * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, acceleration * 0.55 * delta)
	_external_wind_velocity = _external_wind_velocity.move_toward(Vector3.ZERO, 1.8 * delta)
	var vertical_input := 0.0
	if Input.is_key_pressed(KEY_SPACE):
		vertical_input += 1.0
	if Input.is_key_pressed(KEY_CTRL):
		vertical_input -= 1.0
	var surface_height := global_position.y
	if _water_surface.has_method("get_surface_height"):
		surface_height = _water_surface.get_surface_height()
	var target_depth := surface_height + 0.05 + vertical_input * 0.9
	velocity.y = move_toward(velocity.y, (target_depth - global_position.y) * 2.8, 5.0 * delta)
	move_and_slide()
	_update_visual_facing(delta)

func get_stamina_ratio() -> float:
	return stamina / maxf(maximum_stamina, 0.001)

func apply_wind_force(force: Vector3, delta: float) -> void:
	_external_wind_velocity += force * delta
	_wind_camera_shake = maxf(_wind_camera_shake, clampf(force.length() * 0.0018, 0.0, 0.055))
	var horizontal := Vector2(_external_wind_velocity.x, _external_wind_velocity.z)
	if horizontal.length() > max_wind_drift_speed:
		horizontal = horizontal.normalized() * max_wind_drift_speed
	_external_wind_velocity.x = horizontal.x
	_external_wind_velocity.z = horizontal.y
	_external_wind_velocity.y = clampf(_external_wind_velocity.y, -2.0, 2.0)

func _update_visual_facing(delta: float) -> void:
	if not is_instance_valid(visual_root):
		return
	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	if horizontal_velocity.length_squared() < 0.025:
		return
	var desired_yaw := atan2(-velocity.x, -velocity.z) - rotation.y
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, desired_yaw, minf(9.0 * delta, 1.0))

func _setup_camera_controller() -> void:
	_camera_controller = Node.new()
	_camera_controller.name = "CameraController"
	_camera_controller.set_script(load("res://scripts/camera_controller.gd"))
	_camera_controller.set("actor", self)
	_camera_controller.set("camera_pivot", pivot)
	_camera_controller.set("mouse_sensitivity", mouse_sensitivity)
	_camera_controller.set("look_pitch", look_pitch)
	add_child(_camera_controller)

func _setup_interaction_controller() -> void:
	_interaction_controller = Node.new()
	_interaction_controller.name = "InteractionController"
	_interaction_controller.set_script(load("res://scripts/interaction_controller.gd"))
	_interaction_controller.set("actor", self)
	_interaction_controller.set("view_camera", camera)
	add_child(_interaction_controller)

func _get_interaction_target() -> Node:
	if is_instance_valid(_interaction_controller) and _interaction_controller.has_method("get_target"):
		return _interaction_controller.get_target() as Node
	return null

func _interact() -> void:
	var target := _get_interaction_target()
	if is_instance_valid(_interaction_controller) and _interaction_controller.has_method("interact_with"):
		_interaction_controller.interact_with(target)

func _update_interaction_prompt() -> void:
	if not is_instance_valid(interaction_prompt):
		return
	var target := _get_interaction_target() if not get_tree().paused else null
	interaction_prompt.visible = is_instance_valid(target)
	if is_instance_valid(target):
		var action_name := "INTERACT"
		if is_instance_valid(_interaction_controller) and _interaction_controller.has_method("get_interaction_label"):
			action_name = str(_interaction_controller.get_interaction_label(target))
		interaction_text.text = action_name

func _create_stamina_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "GameplayHUD"
	hud.layer = 5
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)

	var stamina_panel := PanelContainer.new()
	stamina_panel.name = "StaminaPanel"
	stamina_panel.anchor_left = 0.035
	stamina_panel.anchor_right = 0.235
	stamina_panel.anchor_top = 0.91
	stamina_panel.anchor_bottom = 0.985
	stamina_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.035, 0.04, 0.84), Color(0.72, 0.66, 0.48, 0.65), 12))
	var stamina_layout := VBoxContainer.new()
	stamina_layout.add_theme_constant_override("separation", 5)
	stamina_panel.add_child(stamina_layout)
	var stamina_title := Label.new()
	stamina_title.text = "STAMINA"
	stamina_title.add_theme_font_size_override("font_size", 11)
	stamina_title.add_theme_color_override("font_color", Color(0.88, 0.84, 0.73))
	stamina_layout.add_child(stamina_title)
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0.0
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(180.0, 9.0)
	stamina_bar.add_theme_stylebox_override("background", _panel_style(Color(0.09, 0.10, 0.10, 0.95), Color(0.22, 0.24, 0.22, 1.0), 5))
	stamina_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.79, 0.66, 0.36, 1.0), Color(0.79, 0.66, 0.36, 1.0), 5))
	stamina_layout.add_child(stamina_bar)
	hud.add_child(stamina_panel)

	controls_panel = PanelContainer.new()
	controls_panel.name = "ControlsCard"
	controls_panel.anchor_left = 0.765
	controls_panel.anchor_right = 0.975
	controls_panel.anchor_top = 0.035
	controls_panel.anchor_bottom = 0.54
	controls_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.018, 0.027, 0.031, 0.86), Color(0.72, 0.66, 0.48, 0.72), 14))
	var controls_layout := VBoxContainer.new()
	controls_layout.add_theme_constant_override("separation", 7)
	controls_panel.add_child(controls_layout)
	var controls_header := HBoxContainer.new()
	controls_layout.add_child(controls_header)
	var controls_title := Label.new()
	controls_title.text = "FIELD CONTROLS"
	controls_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_title.add_theme_font_size_override("font_size", 13)
	controls_title.add_theme_color_override("font_color", Color(0.91, 0.83, 0.65))
	controls_header.add_child(controls_title)
	var toggle_hint := Label.new()
	toggle_hint.text = "F1"
	toggle_hint.add_theme_font_size_override("font_size", 11)
	toggle_hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.72))
	controls_header.add_child(toggle_hint)
	_add_control_row(controls_layout, "WASD / ARROWS", "Move")
	_add_control_row(controls_layout, "MOUSE", "Look around")
	_add_control_row(controls_layout, "SHIFT", "Run")
	_add_control_row(controls_layout, "SPACE", "Jump / swim up")
	_add_control_row(controls_layout, "CTRL", "Swim down")
	_add_control_row(controls_layout, "E", "Interact")
	_add_control_row(controls_layout, "B / R / P", "Bark / drink / play")
	_add_control_row(controls_layout, "Q / C", "Sniff / sit")
	_add_control_row(controls_layout, "F2", "Toggle mouse for UI buttons")
	_add_control_row(controls_layout, "ESC", "Pause")
	hud.add_child(controls_panel)
	_create_action_bar(hud)

	interaction_prompt = PanelContainer.new()
	interaction_prompt.name = "ContextInteractionPrompt"
	interaction_prompt.anchor_left = 0.34
	interaction_prompt.anchor_right = 0.66
	interaction_prompt.anchor_top = 0.82
	interaction_prompt.anchor_bottom = 0.90
	interaction_prompt.visible = false
	interaction_prompt.add_theme_stylebox_override("panel", _panel_style(Color(0.018, 0.027, 0.031, 0.92), Color(0.84, 0.72, 0.45, 0.9), 14))
	var prompt_row := HBoxContainer.new()
	prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_row.add_theme_constant_override("separation", 12)
	interaction_prompt.add_child(prompt_row)
	var keycap := _make_keycap("E", true)
	prompt_row.add_child(keycap)
	interaction_text = Label.new()
	interaction_text.text = "INTERACT"
	interaction_text.add_theme_font_size_override("font_size", 15)
	interaction_text.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84))
	prompt_row.add_child(interaction_text)
	hud.add_child(interaction_prompt)


func _create_action_bar(hud: CanvasLayer) -> void:
	action_bar = PanelContainer.new()
	action_bar.name = "DogActionBar"
	action_bar.anchor_left = 0.245
	action_bar.anchor_right = 0.755
	action_bar.anchor_top = 0.905
	action_bar.anchor_bottom = 0.99
	action_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.018, 0.027, 0.031, 0.9), Color(0.72, 0.66, 0.48, 0.78), 13))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	action_bar.add_child(layout)
	var heading := Label.new()
	heading.text = "MOTHER DOG ACTIONS  •  F2: CLICK MODE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 9)
	heading.add_theme_color_override("font_color", Color(0.82, 0.77, 0.65))
	layout.add_child(heading)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 7)
	layout.add_child(buttons)
	_add_action_button(buttons, "B  BARK", "bark")
	_add_action_button(buttons, "R  DRINK", "drink")
	_add_action_button(buttons, "P  PLAY", "play")
	_add_action_button(buttons, "Q  SNIFF", "sniff")
	_add_action_button(buttons, "C  SIT", "sit")
	hud.add_child(action_bar)

func _add_action_button(parent: HBoxContainer, caption: String, action_name: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(91.0, 34.0)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.12, 0.15, 0.15, 0.98), Color(0.57, 0.58, 0.51, 0.9), 8))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.25, 0.24, 0.18, 1.0), Color(0.91, 0.75, 0.42, 1.0), 8))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.34, 0.27, 0.16, 1.0), Color(0.96, 0.79, 0.45, 1.0), 8))
	button.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.69))
	button.add_theme_font_size_override("font_size", 10)
	button.pressed.connect(_perform_dog_action.bind(action_name))
	parent.add_child(button)

func _perform_dog_action(action_name: String) -> void:
	if get_tree().paused:
		return
	match action_name:
		"bark":
			_play_dog_action_pose("bark", 1.0)
			var startled := 0
			for chicken in get_tree().get_nodes_in_group("farm_chickens"):
				if chicken is Node3D and global_position.distance_to(chicken.global_position) <= 12.0 and chicken.has_method("react_to_bark"):
					chicken.react_to_bark(self)
					startled += 1
			GameManager.set_message("You bark loudly. Nearby chickens scatter." if startled > 0 else "A sharp bark echoes through the area.")
		"drink":
			if is_swimming:
				GameManager.set_message("You are swimming. Find a safe riverbank to drink.")
				return
			var nearest_water: Node3D
			var water_distance := INF
			for water in get_tree().get_nodes_in_group("water_current"):
				if water is Node3D:
					var distance := global_position.distance_to(water.global_position)
					if distance < water_distance:
						water_distance = distance
						nearest_water = water
			if is_instance_valid(nearest_water) and water_distance <= 7.0:
				_play_dog_action_pose("drink", 2.2)
				GameManager.set_message("You lower your head and drink from the river.")
			else:
				GameManager.set_message("Find the river or another water source before drinking.")
		"play":
			var invited := 0
			for puppy in get_tree().get_nodes_in_group("dog_pack"):
				if puppy is Node3D and global_position.distance_to(puppy.global_position) <= 8.0 and puppy.has_method("respond_to_play"):
					puppy.respond_to_play(self)
					invited += 1
			_play_dog_action_pose("play", 2.8)
			GameManager.set_message("The puppies bounce and play with you." if invited > 0 else "No puppies are close enough to play.")
		"sniff":
			_play_dog_action_pose("sniff", 1.8)
			var nearest_clue: Node3D
			var clue_distance := 99999.0
			for group_name in ["scent_marker", "scent_clue", "scent_trail"]:
				for clue in get_tree().get_nodes_in_group(group_name):
					if clue is Node3D:
						var distance := global_position.distance_to(clue.global_position)
						if distance < clue_distance:
							clue_distance = distance
							nearest_clue = clue
			if is_instance_valid(nearest_clue) and clue_distance <= 24.0:
				var local_direction := global_transform.basis.inverse() * (nearest_clue.global_position - global_position).normalized()
				var direction_text := "ahead" if local_direction.z < -0.35 else ("behind" if local_direction.z > 0.35 else ("to your left" if local_direction.x < 0.0 else "to your right"))
				if nearest_clue.has_method("reveal_scent"):
					nearest_clue.reveal_scent(self)
				var clue_hint := str(nearest_clue.get_scent_hint()) if nearest_clue.has_method("get_scent_hint") else "You catch a scent"
				GameManager.set_message("%s %s, about %.0f metres away." % [clue_hint, direction_text, clue_distance])
			else:
				GameManager.set_message("You search the air, but there is no authored scent trail nearby yet.")
		"sit":
			if is_swimming:
				GameManager.set_message("Find dry ground before sitting down.")
				return
			_play_dog_action_pose("sit", 3.5)
			GameManager.set_message("You sit down and take a short rest.")
		_:
			return

func _play_dog_action_pose(action_name: String, duration: float) -> void:
	_current_dog_action = action_name
	_dog_action_timer = duration
	if is_instance_valid(visual_root) and visual_root.has_method("play_action_pose"):
		visual_root.play_action_pose(action_name, duration)

func _clear_dog_action_pose() -> void:
	_current_dog_action = ""
	_dog_action_timer = 0.0
	if is_instance_valid(visual_root) and visual_root.has_method("clear_action_pose"):
		visual_root.clear_action_pose()

func _add_control_row(parent: VBoxContainer, key_text: String, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	parent.add_child(row)
	row.add_child(_make_keycap(key_text, false))
	var label := Label.new()
	label.text = description
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.81, 0.83, 0.79))
	row.add_child(label)

func _make_keycap(key_text: String, prominent: bool) -> PanelContainer:
	var key := PanelContainer.new()
	var key_width := maxf(54.0, float(key_text.length()) * 7.0 + 18.0)
	key.custom_minimum_size = Vector2(key_width if not prominent else 42.0, 27.0 if not prominent else 34.0)
	key.add_theme_stylebox_override("panel", _panel_style(
		Color(0.16, 0.18, 0.17, 0.98) if not prominent else Color(0.48, 0.36, 0.17, 1.0),
		Color(0.57, 0.58, 0.51, 0.9) if not prominent else Color(0.96, 0.78, 0.42, 1.0),
		7
	))
	var label := Label.new()
	label.text = key_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10 if not prominent else 15)
	label.add_theme_color_override("font_color", Color(0.98, 0.97, 0.91))
	key.add_child(label)
	return key

func _panel_style(background: Color, border: Color, corner_radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(corner_radius)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style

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
	panel.anchor_top = 0.32
	panel.anchor_bottom = 0.72
	panel.add_theme_constant_override("separation", 14)
	shade.add_child(panel)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	panel.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "RESUME"
	resume_button.custom_minimum_size = Vector2(280, 48)
	resume_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_pause_button(resume_button)
	resume_button.pressed.connect(_resume_game)
	panel.add_child(resume_button)
	var save_button := Button.new()
	save_button.text = "SAVE PROGRESS"
	save_button.custom_minimum_size = Vector2(280, 48)
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_pause_button(save_button)
	save_button.pressed.connect(func():
		GameManager.save_game()
		GameManager.set_message("Progress saved.")
	)
	panel.add_child(save_button)
	var menu_button := Button.new()
	menu_button.text = "MAIN MENU"
	menu_button.custom_minimum_size = Vector2(280, 48)
	menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_pause_button(menu_button)
	menu_button.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	panel.add_child(menu_button)

func _style_pause_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.12, 0.15, 0.15, 0.96), Color(0.62, 0.57, 0.43, 0.8), 9))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.25, 0.24, 0.18, 0.98), Color(0.91, 0.75, 0.42, 1.0), 9))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.34, 0.27, 0.16, 1.0), Color(0.96, 0.79, 0.45, 1.0), 9))
	button.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.69))
	button.add_theme_font_size_override("font_size", 14)

func _resume_game() -> void:
	if pause_layer != null:
		pause_layer.queue_free()
		pause_layer = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
