extends Area3D
## Starts the ridge storm from a distant approach, not immediately after the cave.
## The player can see and approach the storm before the wind reaches full strength.

@export_node_path("Node3D") var storm_controller_path: NodePath = NodePath("../StormController")
@export var trigger_once := true
@export var checkpoint := "storm_front"

var _has_triggered := false
var _storm_controller: Node3D
var _cinematic_director: Node

func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	_storm_controller = get_node_or_null(storm_controller_path) as Node3D
	_cinematic_director = Node.new()
	_cinematic_director.name = "CinematicDirector"
	_cinematic_director.set_script(load("res://scripts/cinematic_director.gd"))
	add_child(_cinematic_director)
	if not is_instance_valid(_storm_controller):
		push_error("Storm Ridge encounter: StormController node is missing.")
		return
	# A streamed region can load around a player who is already inside its trigger.
	await get_tree().physics_frame
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_start_encounter(body)
			break

func _on_body_entered(body: Node3D) -> void:
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_start_encounter(body)

func _start_encounter(actor: Node3D) -> void:
	if _has_triggered and trigger_once:
		return
	if not is_instance_valid(_storm_controller):
		return
	if not _storm_controller.has_method("start_storm"):
		push_error("Storm Ridge encounter: configured controller has no start_storm() method.")
		return
	_has_triggered = true
	_storm_controller.call("start_storm")
	AudioDirector.enter_storm()
	if checkpoint == "storm_front":
		GameManager.last_checkpoint = checkpoint
		GameManager.save_game()
	if is_instance_valid(_cinematic_director) and is_instance_valid(actor):
		await _cinematic_director.play_environmental_beat(actor, _storm_controller.global_position, 1.6, 0.022, 3)
