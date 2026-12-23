extends Area3D
## Reusable story-authored petal trigger.
## Authors must set milestone_id only after confirming the event in the original
## narrative. An empty ID is deliberately inert: no anonymous petals.

signal milestone_awarded(milestone_id: String, petal_number: int)

@export var milestone_id := ""
@export var disable_after_award := true

var _consumed := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if _consumed or not is_instance_valid(body):
		return
	if not body.is_in_group("player") or not body.is_in_group("playable_puppy"):
		return
	if GameManager.story_phase != GameManager.StoryPhase.PUPPY_JOURNEY:
		return
	if not GameManager.story_flags.get("flower_countdown_started", false):
		return
	var stable_id := milestone_id.strip_edges()
	if stable_id.is_empty():
		push_warning("THE LAST PETAL: petal trigger has no confirmed milestone_id; no petal was consumed.")
		return
	if GameManager.advance_flower_progress(1, stable_id):
		_consumed = true
		if disable_after_award:
			monitoring = false
		milestone_awarded.emit(stable_id, GameManager.flower_progress)
