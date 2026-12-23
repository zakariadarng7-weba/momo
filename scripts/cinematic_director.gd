extends Node
## Reusable short-form cinematic direction for gameplay events.
## It temporarily owns the camera and input, then restores player control.

@export var letterbox_height := 54.0
@export var camera_blend_seconds := 0.85
@export var exit_blend_seconds := 0.55

var _playing := false

func play_environmental_beat(
	actor: Node3D,
	focus_point: Vector3,
	hold_seconds: float = 1.15,
	impact_shake_strength: float = 0.0,
	impact_shake_pulses: int = 3
) -> void:
	if _playing or not is_inside_tree() or not is_instance_valid(actor):
		return
	var viewport := get_viewport()
	var gameplay_camera := viewport.get_camera_3d()
	if not is_instance_valid(gameplay_camera):
		return
	_playing = true
	_set_actor_control(actor, false)

	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root):
		_set_actor_control(actor, true)
		_playing = false
		return
	var stage := Node3D.new()
	stage.name = "EnvironmentalCinematicStage"
	scene_root.add_child(stage)
	var shot_camera := Camera3D.new()
	shot_camera.name = "EnvironmentalCinematicCamera"
	shot_camera.fov = clampf(gameplay_camera.fov - 5.0, 34.0, 58.0)
	stage.add_child(shot_camera)
	shot_camera.global_transform = gameplay_camera.global_transform

	var forward := -actor.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var target_position := actor.global_position - forward * 3.6 + Vector3.UP * 2.1
	shot_camera.global_position = target_position
	shot_camera.look_at(focus_point, Vector3.UP)
	var target_rotation := shot_camera.global_rotation
	shot_camera.global_transform = gameplay_camera.global_transform
	shot_camera.current = true

	var overlay := CanvasLayer.new()
	overlay.name = "EnvironmentalCinematicBars"
	overlay.layer = 110
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	stage.add_child(overlay)
	var top_bar := ColorRect.new()
	top_bar.name = "TopLetterbox"
	top_bar.color = Color.BLACK
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.anchor_right = 1.0
	top_bar.offset_bottom = 0.0
	overlay.add_child(top_bar)
	var bottom_bar := ColorRect.new()
	bottom_bar.name = "BottomLetterbox"
	bottom_bar.color = Color.BLACK
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = 0.0
	overlay.add_child(bottom_bar)

	var enter := create_tween()
	enter.set_parallel(true)
	enter.set_trans(Tween.TRANS_SINE)
	enter.set_ease(Tween.EASE_IN_OUT)
	enter.tween_property(shot_camera, "global_position", target_position, camera_blend_seconds)
	enter.tween_property(shot_camera, "global_rotation", target_rotation, camera_blend_seconds)
	enter.tween_property(top_bar, "offset_bottom", letterbox_height, camera_blend_seconds)
	enter.tween_property(bottom_bar, "offset_top", -letterbox_height, camera_blend_seconds)
	await enter.finished
	if not is_inside_tree() or not is_instance_valid(actor) or not is_instance_valid(stage):
		if is_instance_valid(gameplay_camera):
			gameplay_camera.current = true
		if is_instance_valid(actor):
			_set_actor_control(actor, true)
		if is_instance_valid(stage):
			stage.queue_free()
		_playing = false
		return
	if impact_shake_strength > 0.0:
		await _play_impact_shake(shot_camera, impact_shake_strength, impact_shake_pulses)
	if hold_seconds > 0.0:
		await get_tree().create_timer(hold_seconds).timeout

	var exit_tween := create_tween()
	exit_tween.set_parallel(true)
	exit_tween.set_trans(Tween.TRANS_SINE)
	exit_tween.set_ease(Tween.EASE_IN_OUT)
	exit_tween.tween_property(top_bar, "offset_bottom", 0.0, exit_blend_seconds)
	exit_tween.tween_property(bottom_bar, "offset_top", 0.0, exit_blend_seconds)
	await exit_tween.finished

	if is_instance_valid(gameplay_camera):
		gameplay_camera.current = true
	if is_instance_valid(stage):
		stage.queue_free()
	_set_actor_control(actor, true)
	_playing = false

func _set_actor_control(actor: Node3D, enabled: bool) -> void:
	# The mother's controller is the CharacterBody3D script itself; the puppy
	# controller is a child component. Support both ownership layouts.
	if actor.has_method("set_control_enabled"):
		actor.call("set_control_enabled", enabled)
		return
	if actor.has_method("set_control_active"):
		actor.call("set_control_active", enabled)
		return
	var mother_controller := actor.get_node_or_null("PlayerController")
	if not is_instance_valid(mother_controller):
		mother_controller = actor.get_node_or_null("MotherPlayerController")
	if not is_instance_valid(mother_controller):
		mother_controller = actor.get_node_or_null("PuppyPlayerController")
	if not is_instance_valid(mother_controller):
		for child in actor.get_children():
			if child.has_method("set_control_enabled") or child.has_method("set_control_active"):
				mother_controller = child
				break
	if not is_instance_valid(mother_controller):
		return
	if mother_controller.has_method("set_control_enabled"):
		mother_controller.call("set_control_enabled", enabled)
	elif mother_controller.has_method("set_control_active"):
		mother_controller.call("set_control_active", enabled)


func _play_impact_shake(camera: Camera3D, strength: float, pulses: int) -> void:
	if not is_instance_valid(camera) or strength <= 0.0:
		return
	var shake := create_tween()
	shake.set_trans(Tween.TRANS_SINE)
	shake.set_ease(Tween.EASE_OUT)
	for pulse in range(maxi(pulses, 1)):
		var direction := 1.0 if pulse % 2 == 0 else -1.0
		shake.tween_property(camera, "h_offset", strength * direction, 0.045)
	shake.tween_property(camera, "h_offset", 0.0, 0.12)
	await shake.finished
