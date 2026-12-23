extends CharacterBody3D

@export var walk_speed := 4.2
@export var sprint_speed := 6.8
@export var acceleration := 13.0
@export var mouse_sensitivity := 0.0022
@export var jump_impulse := 4.1
@export var maximum_stamina := 100.0
@export var stamina_drain_rate := 22.0
@export var stamina_recovery_rate := 15.0
@onready var pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var look_pitch := -0.12
var pause_layer: CanvasLayer
var stamina_bar: ProgressBar
var is_swimming := false
var _water_surface: Node3D
var _external_wind_velocity := Vector3.ZERO
var stamina := 100.0
@onready var visual_root: Node3D = get_node_or_null("DogVisual")

func _ready() -> void:
	add_to_group("wind_reactive")
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.current = true
	_create_stamina_hud()

func _process(_delta: float) -> void:
	if is_instance_valid(stamina_bar):
		stamina_bar.value = get_stamina_ratio() * 100.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and get_tree().paused == false and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		look_pitch = clampf(look_pitch - event.relative.y * mouse_sensitivity, -1.05, 0.65)
		pivot.rotation.x = look_pitch
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			_resume_game()
		else:
			_pause_game()
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("interact") and not get_tree().paused:
		_interact()

func _physics_process(delta: float) -> void:
	if get_tree().paused:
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
	is_swimming = active
	_water_surface = water_surface
	if active:
		add_to_group("swimming")
		velocity.y = 0.0
	else:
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

func _update_visual_facing(delta: float) -> void:
	if not is_instance_valid(visual_root):
		return
	var horizontal_velocity := Vector2(velocity.x, velocity.z)
	if horizontal_velocity.length_squared() < 0.025:
		return
	var desired_yaw := atan2(-velocity.x, -velocity.z) - rotation.y
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, desired_yaw, minf(9.0 * delta, 1.0))

func _interact() -> void:
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * 3.2
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("interact"):
		hit.collider.interact(self)

func _create_stamina_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "DogStaminaHUD"
	hud.layer = 5
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.anchor_left = 0.035
	panel.anchor_right = 0.23
	panel.anchor_top = 0.925
	panel.anchor_bottom = 0.985
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	panel.add_child(layout)
	var title := Label.new()
	title.text = "STAMINA"
	title.add_theme_font_size_override("font_size", 11)
	layout.add_child(title)
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0.0
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(180.0, 10.0)
	layout.add_child(stamina_bar)
	hud.add_child(panel)
	add_child(hud)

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
	resume_button.custom_minimum_size.y = 48
	resume_button.pressed.connect(_resume_game)
	panel.add_child(resume_button)
	var save_button := Button.new()
	save_button.text = "SAVE PROGRESS"
	save_button.custom_minimum_size.y = 48
	save_button.pressed.connect(func():
		GameManager.save_game()
		GameManager.set_message("Progress saved.")
	)
	panel.add_child(save_button)
	var menu_button := Button.new()
	menu_button.text = "MAIN MENU"
	menu_button.custom_minimum_size.y = 48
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
