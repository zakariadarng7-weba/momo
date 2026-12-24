extends Node
## Final story reveal for THE LAST PETAL.
##
## The puppy must first witness the gang's non-graphic killing of his mother
## and only then experience the gradual red-eye transformation. The silhouette
## staging is an intentional fallback until final rigged character scenes are
## authored; it never depicts gore or a visible beheading.

@export var puppy: Node3D
@export var flower_progress_node: Node
@export var mother_fate_silhouette: Node3D
@export var reveal_camera: Camera3D
@export var reveal_audio: AudioStreamPlayer
@export var mother_silhouette_scene: PackedScene
@export var gang_silhouette_scene: PackedScene
@export_range(0.8, 5.0, 0.1) var silhouette_hold_seconds := 2.2
@export_range(0.8, 5.0, 0.1) var eye_change_seconds := 2.8
@export var red_eye_color := Color(0.82, 0.012, 0.025, 1.0)

var _puppy_arrived_too_late := false
var _final_petal_animation_finished := false
var _reveal_started := false
var _cinematic_root: Node3D
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _gang_arm_pivot: Node3D
var _mother_silhouette_root: Node3D
var _gang_silhouette_root: Node3D
var _secondary_gang_silhouette_root: Node3D

func _ready() -> void:
	if is_instance_valid(mother_fate_silhouette):
		mother_fate_silhouette.hide()
	if is_instance_valid(flower_progress_node):
		if flower_progress_node.has_signal("final_petal_fallen"):
			var callback := Callable(self, "_on_final_petal_fallen")
			if not flower_progress_node.is_connected("final_petal_fallen", callback):
				flower_progress_node.connect("final_petal_fallen", callback)
		if GameManager.flower_progress >= GameManager.FLOWER_PETAL_COUNT:
			_final_petal_animation_finished = true

## Call only from the authored final-location arrival trigger.
func notify_puppy_arrived_too_late() -> void:
	if _puppy_arrived_too_late:
		return
	_puppy_arrived_too_late = true
	_try_start_final_reveal()

func _on_final_petal_fallen() -> void:
	_final_petal_animation_finished = true
	_try_start_final_reveal()

func _try_start_final_reveal() -> void:
	if _reveal_started or not _puppy_arrived_too_late or not _final_petal_animation_finished:
		return
	# A legacy save may contain twelve petals from an older, non-gated system.
	# The ending is valid only after the puppy chapter actually started its
	# countdown; stored petal count alone must never unlock the mother's fate.
	if not GameManager.story_flags.get("flower_countdown_started", false):
		return
	if GameManager.flower_progress < GameManager.FLOWER_PETAL_COUNT:
		return
	if not is_instance_valid(puppy):
		push_warning("THE LAST PETAL: final reveal has no witness puppy reference.")
		return
	_reveal_started = true
	_play_final_reveal()

func _play_final_reveal() -> void:
	_lock_puppy_controls()
	_build_cinematic_stage()
	_build_fade_layer()
	if is_instance_valid(reveal_camera):
		reveal_camera.current = true

	if is_instance_valid(reveal_audio):
		reveal_audio.play()
	_fade_danger_score_for_reveal()

	await _fade_to(0.0, 0.85)
	_animate_silhouette_reveal()
	await get_tree().create_timer(silhouette_hold_seconds).timeout

	# The decisive movement is deliberately hidden by a full cut to black:
	# the gang's raised-arm silhouette, the mother's fall and the puppy's
	# reaction communicate the beheading without depicting injury or gore.
	await _fade_to(1.0, 0.38)
	await get_tree().create_timer(0.55).timeout
	_hide_silhouette_stage()
	_move_camera_to_puppy_closeup()
	await _fade_to(0.18, 0.9)

	# This transformation is caused by what the puppy has just witnessed.
	await _turn_witness_eyes_red()
	await get_tree().create_timer(1.35).timeout
	await _fade_to(1.0, 1.15)

	if GameManager.story_phase == GameManager.StoryPhase.PUPPY_JOURNEY:
		GameManager.advance_story_phase(GameManager.StoryPhase.ENDING)

func _lock_puppy_controls() -> void:
	var controller := puppy.get_node_or_null("PuppyPlayerController")
	if is_instance_valid(controller) and controller.has_method("set_control_active"):
		controller.set_control_active(false)
	if puppy is CharacterBody3D:
		var body := puppy as CharacterBody3D
		body.velocity = Vector3.ZERO

func _build_cinematic_stage() -> void:
	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root):
		return
	_cinematic_root = Node3D.new()
	_cinematic_root.name = "FinalRevealCinematicStage"
	scene_root.add_child(_cinematic_root)

	var forward := -puppy.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var right := puppy.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var origin := puppy.global_position + forward * 7.2
	origin.y = puppy.global_position.y

	# Use authored silhouettes when supplied; otherwise create a restrained,
	# distant shadow composition so the blocking is still testable in-engine.
	if is_instance_valid(mother_fate_silhouette):
		_mother_silhouette_root = mother_fate_silhouette
		mother_fate_silhouette.show()
	elif mother_silhouette_scene != null:
		_mother_silhouette_root = mother_silhouette_scene.instantiate() as Node3D
		if is_instance_valid(_mother_silhouette_root):
			_cinematic_root.add_child(_mother_silhouette_root)
			_mother_silhouette_root.global_position = origin - right * 1.15
	else:
		_mother_silhouette_root = _build_mother_shadow(origin - right * 1.15)

	var gang_root: Node3D
	if gang_silhouette_scene != null:
		gang_root = gang_silhouette_scene.instantiate() as Node3D
		if is_instance_valid(gang_root):
			_cinematic_root.add_child(gang_root)
			gang_root.global_position = origin + right * 0.65
	else:
		gang_root = _build_gang_shadow(origin + right * 0.65)
	if is_instance_valid(gang_root):
		_gang_silhouette_root = gang_root
		_gang_arm_pivot = gang_root.get_node_or_null("RaisedArmPivot") as Node3D

	# A second, still silhouette makes the presence of a gang legible without
	# inventing identities, dialogue, weapons, or additional story actions.
	if gang_silhouette_scene == null:
		_secondary_gang_silhouette_root = _build_secondary_gang_shadow(origin + right * 2.0 + Vector3(0.0, 0.0, -0.75))

	if not is_instance_valid(reveal_camera):
		reveal_camera = Camera3D.new()
		reveal_camera.name = "FinalRevealCamera"
		_cinematic_root.add_child(reveal_camera)
		reveal_camera.fov = 43.0
		reveal_camera.near = 0.05
		reveal_camera.global_position = puppy.global_position - forward * 3.4 + Vector3.UP * 1.65
		reveal_camera.look_at(origin + Vector3.UP * 0.9, Vector3.UP)

	var rim := SpotLight3D.new()
	rim.name = "SilhouetteRimLight"
	_cinematic_root.add_child(rim)
	rim.light_color = Color(0.42, 0.53, 0.68)
	rim.light_energy = 3.2
	rim.spot_range = 18.0
	rim.spot_angle = 58.0
	rim.shadow_enabled = true
	rim.global_position = origin + Vector3.UP * 4.5 + forward * 2.4
	rim.look_at(puppy.global_position + Vector3.UP * 0.7, Vector3.UP)

func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "FinalRevealCinematicOverlay"
	_fade_layer.layer = 120
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "CinematicFade"
	_fade_rect.color = Color.BLACK
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)

	# Letterbox framing is introduced only for the final cinematic.
	var top_bar := ColorRect.new()
	top_bar.name = "LetterboxTop"
	top_bar.color = Color.BLACK
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 58.0
	_fade_layer.add_child(top_bar)
	var bottom_bar := ColorRect.new()
	bottom_bar.name = "LetterboxBottom"
	bottom_bar.color = Color.BLACK
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -58.0
	_fade_layer.add_child(bottom_bar)

func _fade_to(alpha: float, duration: float) -> void:
	if not is_instance_valid(_fade_rect):
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_fade_rect, "color:a", alpha, duration)
	await tween.finished

func _animate_silhouette_reveal() -> void:
	if is_instance_valid(reveal_camera) and is_instance_valid(_cinematic_root):
		var current_position := reveal_camera.global_position
		var target_position := current_position + (puppy.global_position - current_position).normalized() * 0.65
		var camera_tween := create_tween()
		camera_tween.set_trans(Tween.TRANS_SINE)
		camera_tween.set_ease(Tween.EASE_IN_OUT)
		camera_tween.tween_property(reveal_camera, "global_position", target_position, silhouette_hold_seconds)

	if is_instance_valid(_gang_arm_pivot):
		var arm_tween := create_tween()
		arm_tween.set_trans(Tween.TRANS_CUBIC)
		arm_tween.set_ease(Tween.EASE_IN_OUT)
		arm_tween.tween_property(_gang_arm_pivot, "rotation.x", -1.35, 0.7)
		arm_tween.tween_interval(0.35)
		arm_tween.tween_property(_gang_arm_pivot, "rotation.x", 0.95, 0.28)

	if is_instance_valid(_mother_silhouette_root):
		var mother_tween := create_tween()
		mother_tween.set_trans(Tween.TRANS_CUBIC)
		mother_tween.set_ease(Tween.EASE_IN)
		mother_tween.tween_interval(0.95)
		mother_tween.tween_property(_mother_silhouette_root, "position:y", _mother_silhouette_root.position.y - 0.35, 0.7)
		mother_tween.parallel().tween_property(_mother_silhouette_root, "rotation:x", 0.72, 0.7)

func _move_camera_to_puppy_closeup() -> void:
	if not is_instance_valid(reveal_camera) or not is_instance_valid(puppy):
		return
	var forward := -puppy.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	reveal_camera.global_position = puppy.global_position + forward * 1.15 + Vector3.UP * 0.42
	reveal_camera.look_at(puppy.global_position + Vector3.UP * 0.30, Vector3.UP)
	reveal_camera.fov = 31.0

func _hide_silhouette_stage() -> void:
	# Keep the cinematic camera and rim-light parent alive for the puppy close-up.
	# Hide only the staged actors; hiding the whole root would disable its camera.
	if is_instance_valid(_mother_silhouette_root):
		_mother_silhouette_root.hide()
	if is_instance_valid(_gang_silhouette_root):
		_gang_silhouette_root.hide()
	if is_instance_valid(_secondary_gang_silhouette_root):
		_secondary_gang_silhouette_root.hide()

func _fade_danger_score_for_reveal() -> void:
	if is_instance_valid(AudioDirector.danger_player):
		var tween := create_tween()
		tween.tween_property(AudioDirector.danger_player, "volume_db", -25.0, 1.4)

func _build_mother_shadow(at: Vector3) -> Node3D:
	# Use the same authored dog asset as the playable mother when it imports.
	# The dark override keeps the decisive action readable without graphic detail.
	if ResourceLoader.exists("res://dogs/Untitled.blend"):
		var dog_scene := load("res://dogs/Untitled.blend") as PackedScene
		if dog_scene != null:
			var authored_dog := dog_scene.instantiate() as Node3D
			if is_instance_valid(authored_dog):
				authored_dog.name = "MotherFateShadow"
				_cinematic_root.add_child(authored_dog)
				authored_dog.global_position = at
				_apply_shadow_material_recursive(authored_dog, _shadow_material())
				return authored_dog

	# Procedural silhouette remains only as an import-failure fallback.
	var root := Node3D.new()
	root.name = "MotherFateShadow"
	_cinematic_root.add_child(root)
	root.global_position = at
	var shadow := _shadow_material()
	var body := MeshInstance3D.new()
	body.name = "MotherBodySilhouette"
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.24
	body_mesh.height = 1.05
	body.mesh = body_mesh
	body.rotation.x = PI * 0.5
	body.position = Vector3(0.0, 0.43, 0.0)
	body.material_override = shadow
	root.add_child(body)
	var chest := MeshInstance3D.new()
	var chest_mesh := SphereMesh.new()
	chest_mesh.radius = 0.27
	chest_mesh.height = 0.42
	chest.mesh = chest_mesh
	chest.position = Vector3(0.0, 0.48, -0.37)
	chest.material_override = shadow
	root.add_child(chest)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.35
	head.mesh = head_mesh
	head.position = Vector3(0.0, 0.64, -0.68)
	head.material_override = shadow
	root.add_child(head)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var ear_mesh := CapsuleMesh.new()
		ear_mesh.radius = 0.055
		ear_mesh.height = 0.25
		ear.mesh = ear_mesh
		ear.position = Vector3(side * 0.14, 0.85, -0.68)
		ear.material_override = shadow
		root.add_child(ear)
	_add_shadow_limb(root, "FrontLegL", Vector3(-0.17, 0.22, -0.35), shadow)
	_add_shadow_limb(root, "FrontLegR", Vector3(0.17, 0.22, -0.35), shadow)
	_add_shadow_limb(root, "BackLegL", Vector3(-0.17, 0.22, 0.34), shadow)
	_add_shadow_limb(root, "BackLegR", Vector3(0.17, 0.22, 0.34), shadow)
	return root

func _apply_shadow_material_recursive(node: Node, material: StandardMaterial3D) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_shadow_material_recursive(child, material)

func _build_gang_shadow(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "GangExecutionerShadow"
	_cinematic_root.add_child(root)
	root.global_position = at
	var shadow := _shadow_material()
	_add_shadow_capsule(root, "Torso", 0.31, 0.95, Vector3(0.0, 1.05, 0.0), shadow)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.42
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.72, 0.0)
	head.material_override = shadow
	root.add_child(head)
	_add_shadow_capsule(root, "LeftLeg", 0.09, 0.82, Vector3(-0.14, 0.38, 0.0), shadow)
	_add_shadow_capsule(root, "RightLeg", 0.09, 0.82, Vector3(0.14, 0.38, 0.0), shadow)
	_add_shadow_capsule(root, "LeftArm", 0.075, 0.8, Vector3(-0.39, 1.0, 0.0), shadow)
	var arm_pivot := Node3D.new()
	arm_pivot.name = "RaisedArmPivot"
	arm_pivot.position = Vector3(0.36, 1.42, 0.0)
	root.add_child(arm_pivot)
	_add_shadow_capsule(arm_pivot, "RightArm", 0.075, 0.85, Vector3(0.0, -0.35, 0.0), shadow)
	return root

func _build_secondary_gang_shadow(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "GangWitnessShadow"
	_cinematic_root.add_child(root)
	root.global_position = at
	var shadow := _shadow_material()
	_add_shadow_capsule(root, "Torso", 0.29, 0.92, Vector3(0.0, 1.0, 0.0), shadow)
	_add_shadow_capsule(root, "Head", 0.18, 0.36, Vector3(0.0, 1.65, 0.0), shadow)
	return root

func _add_shadow_limb(parent: Node3D, node_name: String, at: Vector3, material: StandardMaterial3D) -> void:
	_add_shadow_capsule(parent, node_name, 0.075, 0.48, at, material)

func _add_shadow_capsule(parent: Node3D, node_name: String, radius: float, height: float, at: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh_node.mesh = capsule
	mesh_node.position = at
	mesh_node.material_override = material
	parent.add_child(mesh_node)
	return mesh_node

func _shadow_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.006, 0.009, 0.016, 1.0)
	material.roughness = 1.0
	material.metallic = 0.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _turn_witness_eyes_red() -> void:
	var eye_meshes: Array[MeshInstance3D] = []
	_collect_eye_meshes(puppy, eye_meshes)
	if eye_meshes.is_empty():
		push_warning("THE LAST PETAL: no eye meshes found; add named eye meshes to the final puppy rig.")
		return

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	for eye in eye_meshes:
		var source_material: Material = eye.material_override
		if source_material == null and eye.mesh != null and eye.mesh.get_surface_count() > 0:
			source_material = eye.mesh.surface_get_material(0)

		# Imported Blender eyes are not guaranteed to use StandardMaterial3D.
		# Preserve authored StandardMaterial settings when possible, but always
		# provide a reliable red-eye material for ShaderMaterial/empty surfaces.
		var red_material: StandardMaterial3D
		var starting_color := Color(0.10, 0.035, 0.028, 1.0)
		if source_material is StandardMaterial3D:
			red_material = (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			starting_color = red_material.albedo_color
		else:
			red_material = StandardMaterial3D.new()
			red_material.roughness = 0.38
			red_material.metallic = 0.0
		red_material.albedo_color = starting_color
		eye.material_override = red_material
		red_material.emission_enabled = true
		red_material.emission = red_eye_color
		red_material.emission_energy_multiplier = 0.0
		tween.tween_property(red_material, "albedo_color", red_eye_color, eye_change_seconds)
		tween.tween_property(red_material, "emission_energy_multiplier", 1.8, eye_change_seconds)
	await tween.finished

func _collect_eye_meshes(parent: Node, found: Array[MeshInstance3D]) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D and _is_eye_mesh(child as MeshInstance3D):
			found.append(child as MeshInstance3D)
		_collect_eye_meshes(child, found)


func _is_eye_mesh(mesh_instance: MeshInstance3D) -> bool:
	# Imported character assets often name the eye object, its mesh surface,
	# or its material differently. Check all three authored naming locations.
	var node_name := mesh_instance.name.to_lower()
	if _contains_eye_token(node_name):
		return true

	if mesh_instance.mesh == null:
		return false
	for surface_index in range(mesh_instance.mesh.get_surface_count()):
		var surface_name := mesh_instance.mesh.surface_get_name(surface_index).to_lower()
		if _contains_eye_token(surface_name):
			return true
		var surface_material := mesh_instance.mesh.surface_get_material(surface_index)
		if surface_material != null and _contains_eye_token(surface_material.resource_name.to_lower()):
			return true

	var override_material := mesh_instance.material_override
	return override_material != null and _contains_eye_token(override_material.resource_name.to_lower())


func _contains_eye_token(value: String) -> bool:
	return value.contains("eye") or value.contains("iris") or value.contains("pupil") or value.contains("ocular")
