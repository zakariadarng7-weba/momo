extends Area3D

@export_multiline var message := "The wind carries a distant memory."
@export var checkpoint := ""
@export var one_shot := true
var activated := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if activated and one_shot:
		return
	if not body.is_in_group("player"):
		return
	activated = true
	GameManager.set_message(message)
	if checkpoint == "storm_front":
		AudioDirector.enter_storm()
	if not checkpoint.is_empty():
		GameManager.last_checkpoint = checkpoint
		GameManager.save_game()
