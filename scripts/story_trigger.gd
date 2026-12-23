extends Area3D

@export_multiline var message := "The wind carries a distant memory."
@export var checkpoint := ""
@export var one_shot := true
@export_range(-1, 4, 1) var advance_to_story_phase := -1
## Assign only after the corresponding puppy-story event has been verified.
@export var flower_milestone_id := ""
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
	if not flower_milestone_id.strip_edges().is_empty():
		GameManager.advance_flower_progress(1, flower_milestone_id)
	GameManager.set_message(message)
	if checkpoint == "flooded_crossing":
		# The mother is the only character who enters the flood. The puppies
		# were already locked at their family home when the search began.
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
