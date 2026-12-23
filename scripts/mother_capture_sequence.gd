extends Node
## Attach to the authored gang-capture sequence and call complete_capture()
## only after the mother is visibly restrained. This performs the authorised
## player handoff; it does not invent the gang's choreography.

@export_range(1, 4, 1) var witnessing_puppy_number := 1

var _capture_completed := false


func complete_capture() -> void:
	if _capture_completed:
		return

	var mother := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(mother):
		push_warning("THE LAST PETAL: capture handoff could not find the playable mother.")
		return

	if GameManager.story_phase != GameManager.StoryPhase.MOTHER_SEARCH:
		push_warning("THE LAST PETAL: capture cannot hand off before the mother-search chapter.")
		return

	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root) or not scene_root.has_method("begin_puppy_journey_after_capture"):
		push_warning("THE LAST PETAL: current scene has no puppy-handoff entry point.")
		return

	var selected_number := clampi(witnessing_puppy_number, 1, 4)
	var selected_name := "Puppy_%02d" % selected_number
	var witness: Node3D
	var puppies := get_tree().get_nodes_in_group("companion")
	for puppy in puppies:
		if is_instance_valid(puppy) and puppy.name == selected_name:
			witness = puppy as Node3D
			break

	if not is_instance_valid(witness):
		push_warning("THE LAST PETAL: configured witness puppy was not found: " + selected_name)
		return
	if not witness.has_method("follow_mother_during_capture"):
		push_warning("THE LAST PETAL: witness puppy has no capture-follow behaviour.")
		return

	# Advance the chapter first. The scene's phase handler switches the camera
	# and player group synchronously; no character is stranded if that gate fails.
	if not scene_root.begin_puppy_journey_after_capture(selected_number):
		push_warning("THE LAST PETAL: puppy handoff was rejected; capture state was left unchanged.")
		return

	_capture_completed = true
	# Only the witnessing puppy follows the captured mother. The other three
	# remain together at the reunion point after the player/camera handoff.
	for puppy in puppies:
		if not is_instance_valid(puppy) or puppy == witness:
			continue
		if puppy.has_method("stay_behind_after_flood_separation"):
			puppy.stay_behind_after_flood_separation()

	witness.follow_mother_during_capture(mother)
