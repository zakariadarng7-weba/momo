extends Node
## Reusable proximity perception component for non-player animal actors.
## It reports only bodies in the configured actor group; it does not decide
## whether an animal flees, approaches, or ignores the detected actor.

signal actor_entered(actor: Node3D)
signal actor_exited(actor: Node3D)

@export_range(0.5, 30.0, 0.1) var detection_radius := 3.4
@export var actor_group := "player"
@export_flags_3d_physics var collision_mask := 1

var _area: Area3D
var _sensing_enabled := true
var _tracked_actors: Array[Node3D] = []

func _ready() -> void:
	_area = Area3D.new()
	_area.name = "PerceptionArea"
	_area.collision_layer = 0
	_area.collision_mask = collision_mask
	_area.monitoring = _sensing_enabled
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = detection_radius
	collision.shape = shape
	_area.add_child(collision)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)


func set_sensing_enabled(enabled: bool) -> void:
	_sensing_enabled = enabled
	if is_instance_valid(_area):
		_area.set_deferred("monitoring", enabled)
	if not enabled:
		for actor in _tracked_actors:
			if is_instance_valid(actor):
				actor_exited.emit(actor)
		_tracked_actors.clear()


func get_tracked_actors() -> Array[Node3D]:
	var valid: Array[Node3D] = []
	for actor in _tracked_actors:
		if is_instance_valid(actor):
			valid.append(actor)
	return valid


func _on_body_entered(body: Node3D) -> void:
	if not _sensing_enabled or not is_instance_valid(body):
		return
	if not body.is_in_group(actor_group) or _tracked_actors.has(body):
		return
	_tracked_actors.append(body)
	actor_entered.emit(body)


func _on_body_exited(body: Node3D) -> void:
	if not _tracked_actors.has(body):
		return
	_tracked_actors.erase(body)
	actor_exited.emit(body)
