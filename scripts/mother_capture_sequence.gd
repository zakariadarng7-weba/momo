extends Node
## Attach to the authored gang-capture sequence and call complete_capture()
## from the end of the capture animation/cinematic. This does not invent the
## gang's choreography; it performs the story-authorised puppy handoff.

@export_range(1, 4, 1) var witnessing_puppy_number := 1

func complete_capture() -> void:
	var mother := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(mother):
		push_warning("THE LAST PETAL: capture handoff could not find the playable mother.")
		return

	if GameManager.story_phase != GameManager.StoryPhase.MOTHER_SEARCH:
		push_warning("THE LAST PETAL: capture cannot hand off before the mother-search chapter.")
		return

	var puppies := get_tree().get_nodes_in_group("companion")
	var selected_name := "Puppy_%02d" % clampi(witnessing_puppy_number, 1, 4)
	var witness: Node3D
	for puppy in puppies:
		if not is_instance_valid(puppy):
			continue
		if puppy.name == selected_name:
			witness = puppy as Node3D
			if puppy.has_method("follow_mother_during_capture"):
				puppy.follow_mother_during_capture(mother)
		else:
			# The other three remain at the reunion point; only the witness
			# follows the captured mother, as established by the story.
			if puppy.has_method("stay_behind_after_flood_separation"):
				puppy.stay_behind_after_flood_separation()

	if not is_instance_valid(witness):
		push_warning("THE LAST PETAL: configured witness puppy was not found: " + selected_name)
		return

	# The mother remains visible in the scene, but the player no longer controls her.
	if mother.has_method("set_control_enabled"):
		mother.set_control_enabled(false)

	var scene_root := get_tree().current_scene
	if is_instance_valid(scene_root) and scene_root.has_method("begin_puppy_journey_after_capture"):
		if not scene_root.begin_puppy_journey_after_capture(witnessing_puppy_number):
			push_warning("THE LAST PETAL: puppy handoff is waiting for the mother-search story phase.")
	else:
		push_warning("THE LAST PETAL: current scene has no puppy-handoff entry point.")
