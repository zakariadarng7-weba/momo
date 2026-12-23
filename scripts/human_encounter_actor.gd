extends CharacterBody3D
## Reusable human encounter actor for park visitors and gang members.
## Behaviour is deliberately generic/configurable; do not author story dialogue or chronology here.

enum Profile { FRIENDLY, NEUTRAL, HOSTILE }

@export var profile: Profile = Profile.NEUTRAL
@export var walk_speed := 1.45
@export var chase_speed := 5.0
@export var investigate_speed := 2.1
@export var notice_radius := 7.0
@export var stop_distance := 1.65
@export var stone_range := 8.0
@export var stone_cooldown := 2.4
@export var patrol_radius := 3.5
@export var search_duration := 5.0
@export var search_radius := 2.2
@export var clothing_color := Color(0.28, 0.34, 0.39)

var target: Node3D
var home_position := Vector3.ZERO
var patrol_target := Vector3.ZERO
var _stone_timer := 0.0
var _model: Node3D
var _state := "patrol"
var _capture_completed := false
var _human_ai: Node
var _last_known_target_position := Vector3.ZERO
var _search_timer := 0.0
var _search_waypoint := Vector3.ZERO
var _search_turn_direction := 1.0

func _ready() -> void:
	add_to_group("human_encounter")
	home_position = global_position
	_build_placeholder()
	_choose_patrol_target()
	_setup_human_ai()

func _build_placeholder() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	collision.shape = capsule
	collision.position.y = 0.85
	add_child(collision)
	_model = Node3D.new()
	_model.name = "Human_Blockout"
	add_child(_model)
	var clothes := StandardMaterial3D.new()
	clothes.albedo_color = clothing_color
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.68, 0.49, 0.36)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 1.55
	head.material_override = skin
	_model.add_child(head)
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.29
	torso_mesh.height = 0.82
	torso.mesh = torso_mesh
	torso.position.y = 0.95
	torso.material_override = clothes
	_model.add_child(torso)
	for side in [-1.0, 1.0]:
		var limb := MeshInstance3D.new()
		var limb_mesh := CapsuleMesh.new()
		limb_mesh.radius = 0.075
		limb_mesh.height = 0.7
		limb.mesh = limb_mesh
		limb.position = Vector3(side * 0.14, 0.38, 0)
		limb.material_override = clothes
		_model.add_child(limb)

func _physics_process(delta: float) -> void:
	if _capture_completed:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		velocity.y = -0.5 if is_on_floor() else velocity.y - 19.0 * delta
		move_and_slide()
		return

	_stone_timer = maxf(0.0, _stone_timer - delta)
	var desired := Vector3.ZERO
	var speed := walk_speed
	match _state:
		"chase":
			if not is_instance_valid(target):
				_begin_search(_last_known_target_position)
			else:
				_last_known_target_position = target.global_position
				var chase_offset := target.global_position - global_position
				chase_offset.y = 0.0
				var chase_distance := chase_offset.length()
				if chase_distance > stop_distance:
					desired = chase_offset.normalized()
					speed = chase_speed
				if chase_distance <= stone_range and _stone_timer <= 0.0:
					_throw_warning_stone(target)
		"search":
			_search_timer = maxf(0.0, _search_timer - delta)
			if _search_timer <= 0.0:
				_state = "patrol"
				_choose_patrol_target()
			else:
				var search_offset := _search_waypoint - global_position
				search_offset.y = 0.0
				if search_offset.length() > 0.55:
					desired = search_offset.normalized()
					speed = investigate_speed
				else:
					_model.rotation.y += _search_turn_direction * 0.85 * delta
					if randf() < delta * 0.35:
						_search_turn_direction *= -1.0
						_choose_search_waypoint()
		"patrol":
			var patrol_offset := patrol_target - global_position
			patrol_offset.y = 0.0
			if patrol_offset.length() < 0.65:
				_choose_patrol_target()
			else:
				desired = patrol_offset.normalized()

	velocity.x = move_toward(velocity.x, desired.x * speed, 8.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z * speed, 8.0 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 19.0 * delta
	move_and_slide()
	if desired.length_squared() > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(desired.x, desired.z), 8.0 * delta)

func _setup_human_ai() -> void:
	if profile != Profile.HOSTILE:
		return
	_human_ai = Node.new()
	_human_ai.name = "HumanAI"
	_human_ai.set_script(load("res://scripts/human_ai.gd"))
	_human_ai.set("detection_radius", notice_radius)
	_human_ai.set("actor_group", "player")
	_human_ai.set("collision_mask", 1)
	_human_ai.connect("target_detected", _on_target_detected)
	add_child(_human_ai)

	# Hostile actors use the dedicated vision/cover system for the puppy chapter.
	# The radius-only HumanAI above deliberately ignores playable puppies.
	var puppy_observer := Node.new()
	puppy_observer.name = "PuppyStealthObserver"
	puppy_observer.set_script(load("res://scripts/stealth_observer.gd"))
	puppy_observer.connect("puppy_spotted", _on_target_detected)
	puppy_observer.connect("puppy_lost", _on_puppy_lost)
	add_child(puppy_observer)

func _on_target_detected(who: Node3D) -> void:
	if profile == Profile.HOSTILE and is_instance_valid(who):
		activate_hostility(who)

func _on_puppy_lost(who: Node3D) -> void:
	if not is_instance_valid(who) or target != who or not who.is_in_group("playable_puppy"):
		return
	_last_known_target_position = who.global_position
	target = null
	_begin_search(_last_known_target_position)
	GameManager.set_message("The person is searching nearby. Stay hidden and move away quietly.")

func _begin_search(last_position: Vector3) -> void:
	_last_known_target_position = last_position
	_search_timer = maxf(0.0, search_duration)
	_search_turn_direction = -1.0 if randf() < 0.5 else 1.0
	_state = "search"
	_choose_search_waypoint()

func _choose_search_waypoint() -> void:
	_search_waypoint = _last_known_target_position + Vector3(
		randf_range(-search_radius, search_radius),
		0.0,
		randf_range(-search_radius, search_radius)
	)

func interact(_actor: Node3D) -> void:
	match profile:
		Profile.FRIENDLY:
			GameManager.set_message("The person gives you space.")
		Profile.NEUTRAL:
			GameManager.set_message("The person notices you.")
		Profile.HOSTILE:
			GameManager.set_message("Keep your distance!")

func activate_hostility(who: Node3D) -> void:
	if profile != Profile.HOSTILE or not is_instance_valid(who):
		return
	target = who
	_last_known_target_position = who.global_position
	_state = "chase"
	GameManager.set_message("Someone is chasing you. Keep moving!")

func _choose_patrol_target() -> void:
	patrol_target = home_position + Vector3(randf_range(-patrol_radius, patrol_radius), 0.0, randf_range(-patrol_radius, patrol_radius))

func _throw_warning_stone(victim: Node3D) -> void:
	if not is_instance_valid(victim):
		return
	_stone_timer = stone_cooldown
	var stone := Area3D.new()
	stone.name = "ThrownStone"
	stone.set_script(load("res://scripts/thrown_stone.gd"))
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.27, 0.27, 0.25)
	mesh.material_override = material
	stone.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.2
	collision.shape = shape
	stone.add_child(collision)
	get_tree().current_scene.add_child(stone)
	var heading := (victim.global_position + Vector3(0, 0.35, 0) - (global_position + Vector3(0, 1.25, 0))).normalized()
	var horizontal_heading := Vector3(heading.x, 0.0, heading.z).normalized()
	# Spawn beyond the actor capsule so the projectile does not immediately collide with its owner.
	stone.global_position = global_position + Vector3(0, 1.25, 0) + horizontal_heading * 0.75
	stone.launch(heading)

## Called by the authored gang capture animation/event once the mother has
## actually been restrained. Ordinary hostile encounters do not trigger this.
func complete_mother_capture() -> void:
	if profile != Profile.HOSTILE or _capture_completed:
		return
	var capture_sequence := get_node_or_null("MotherCaptureSequence")
	if not is_instance_valid(capture_sequence) or not capture_sequence.has_method("complete_capture"):
		push_warning("THE LAST PETAL: hostile actor has no mother-capture sequence.")
		return
	capture_sequence.complete_capture()
	if GameManager.story_phase == GameManager.StoryPhase.PUPPY_JOURNEY:
		_capture_completed = true
		target = null
		_state = "capture_complete"
