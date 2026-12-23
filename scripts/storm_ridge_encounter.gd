extends Area3D
## Starts the ridge storm when the playable dog enters its authored encounter volume.
## The storm controller remains dormant while the region is streamed in at a distance.

@export_node_path("Node3D") var storm_controller_path: NodePath = NodePath("../StormController")
@export var trigger_once := true

var _has_triggered := false
var _storm_controller: Node3D

func _ready() -> void:
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	_storm_controller = get_node_or_null(storm_controller_path) as Node3D
	if not is_instance_valid(_storm_controller):
		push_error("Storm Ridge encounter: StormController node is missing.")

func _on_body_entered(body: Node3D) -> void:
	if _has_triggered and trigger_once:
		return
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return
	if not is_instance_valid(_storm_controller):
		return
	if not _storm_controller.has_method("start_storm"):
		push_error("Storm Ridge encounter: configured controller has no start_storm() method.")
		return
	_has_triggered = true
	_storm_controller.call("start_storm")
