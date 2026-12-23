extends Area3D

@export_multiline var message := "The wind carries a distant memory."
@export var checkpoint := ""
@export var one_shot := true
@export_range(-1, 4, 1) var advance_to_story_phase := -1
@export_range(0, 12, 1) var flower_progress_steps := 0
@export var reunite_flood_separated_puppies := false
var activated := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if activated and one_shot:
		return
	if not body.is_in_group("player"):
		return
	activated = true
	if advance_to_story_phase >= 0:
		GameManager.advance_story_phase(advance_to_story_phase)
	if flower_progress_steps > 0:
		GameManager.advance_flower_progress(flower_progress_steps)
	GameManager.set_message(message)
	if reunite_flood_separated_puppies:
		# Authored return-home trigger: the mother and puppies see each other
		# again after her long journey. They may approach and follow her.
		for puppy in get_tree().get_nodes_in_group("companion"):
			if is_instance_valid(puppy) and puppy.has_method("rejoin_after_family_reunion"):
				puppy.rejoin_after_family_reunion(body)
	if checkpoint == "flooded_crossing":
		# The puppies stay behind on the safe bank; only the mother continues
		# through the flood and is separated from them by the current.
		var separated_puppy_positions: Dictionary = {}
		for puppy in get_tree().get_nodes_in_group("companion"):
			if is_instance_valid(puppy) and puppy.has_method("stay_behind_after_flood_separation"):
				separated_puppy_positions[puppy.name] = puppy.global_position
				puppy.stay_behind_after_flood_separation()
		GameManager.story_flags["flood_puppies_left_behind"] = true
		GameManager.story_flags["flood_puppy_positions"] = separated_puppy_positions
		for water in get_tree().get_nodes_in_group("water_current"):
			if water.has_method("start_flood"):
				water.start_flood()
	if checkpoint == "storm_front":
		AudioDirector.enter_storm()
		for storm in get_tree().get_nodes_in_group("tornado_controller"):
			if storm.has_method("start_storm"):
				storm.start_storm()
	if not checkpoint.is_empty():
		GameManager.last_checkpoint = checkpoint
		GameManager.save_game()
