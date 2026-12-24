extends Node
## Reusable, story-gated handoff from the playable mother to the witnessed puppy.
## The flower countdown starts only after the puppy camera and input are active.

var _handoff_in_progress := false

func start_handoff(
	mother: CharacterBody3D,
	puppy: CharacterBody3D,
	family_members: Array[CharacterBody3D],
	flower_node: Node3D,
	flower_asset: Node3D,
	final_reveal_controller: Node
) -> bool:
	if _handoff_in_progress or not is_instance_valid(mother) or not is_instance_valid(puppy):
		return false
	if mother == puppy or puppy.has_node("PuppyPlayerController"):
		return false
	if family_members.size() != 4 or not family_members.has(puppy):
		return false
	if GameManager.story_phase != GameManager.StoryPhase.PUPPY_JOURNEY:
		return false

	_handoff_in_progress = true
	if is_instance_valid(final_reveal_controller):
		final_reveal_controller.set("puppy", puppy)
	if is_instance_valid(flower_node):
		flower_node.visible = true
	if is_instance_valid(flower_asset):
		flower_asset.visible = true

	mother.remove_from_group("player")
	mother.remove_from_group("playable_mother")
	mother.remove_from_group("dog_pack_leader")
	if mother.has_method("set_control_enabled"):
		mother.set_control_enabled(false)

	puppy.add_to_group("player")
	puppy.add_to_group("playable_puppy")
	puppy.add_to_group("dog_pack_leader")
	if puppy.has_method("release_family_home_lock"):
		puppy.release_family_home_lock()
	puppy.set_process(false)
	puppy.set_physics_process(false)

	var camera_pivot := Node3D.new()
	camera_pivot.name = "PuppyCameraPivot"
	camera_pivot.position.y = 0.38
	puppy.add_child(camera_pivot)

	var camera := Camera3D.new()
	camera.name = "PuppyCamera"
	camera.position = Vector3(0, 0.10, 3.7)
	camera.rotation.y = PI
	camera.fov = 78.0
	camera_pivot.add_child(camera)

	var controller := Node.new()
	controller.name = "PuppyPlayerController"
	controller.set_script(load("res://scripts/puppy_player_controller.gd"))
	controller.set("camera_pivot", camera_pivot)
	puppy.add_child(controller)

	# The other three puppies remain at their established family-home positions.
	for member in family_members:
		if member != puppy and is_instance_valid(member) and member.has_method("stay_at_family_location"):
			member.stay_at_family_location(member.global_position)

	GameManager.set_message("You are now guiding one of the puppies.")
	_play_handoff_transition(camera, controller)
	return true


func is_handoff_in_progress() -> bool:
	return _handoff_in_progress


## Camera/input handoff is completed under a brief fade; no story event is added.
func _play_handoff_transition(target_camera: Camera3D, puppy_controller: Node) -> void:
	var transition_layer := CanvasLayer.new()
	transition_layer.name = "PuppyHandoffFade"
	transition_layer.layer = 100
	transition_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(transition_layer)

	var fade := ColorRect.new()
	fade.name = "Fade"
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition_layer.add_child(fade)

	var fade_to_black := create_tween()
	fade_to_black.tween_property(fade, "color:a", 1.0, 0.32)
	await fade_to_black.finished
	if not is_inside_tree() or not is_instance_valid(target_camera):
		if is_instance_valid(transition_layer):
			transition_layer.queue_free()
		_handoff_in_progress = false
		return

	target_camera.current = true
	if is_instance_valid(puppy_controller) and puppy_controller.has_method("set_control_active"):
		puppy_controller.set_control_active(true)

	# The countdown is gated behind the completed playable-character handoff.
	var countdown_started := GameManager.start_flower_countdown()
	if countdown_started or GameManager.story_flags.get("flower_countdown_started", false):
		AudioDirector.start_petal_danger()
		if GameManager.flower_progress > 0:
			AudioDirector.on_petal_fall(GameManager.flower_progress, GameManager.FLOWER_PETAL_COUNT)

	var fade_back := create_tween()
	fade_back.tween_property(fade, "color:a", 0.0, 0.72)
	await fade_back.finished
	if is_instance_valid(transition_layer):
		transition_layer.queue_free()
	_handoff_in_progress = false
