extends Node
## Shared hostile-human perception. This module detects player bodies and
## reports them to the actor; the actor retains its own story-specific response.

signal target_detected(target: Node3D)
signal target_lost(target: Node3D)

@export_range(1.0, 40.0, 0.5) var detection_radius := 7.0
@export var actor_group := "player"
@export_flags_3d_physics var collision_mask := 1

var _area: Area3D
var _targets: Array[Node3D] = []

func _ready() -> void:
	_area = Area3D.new()
	_area.name = "HumanPerceptionArea"
	_area.collision_layer = 0
	_area.collision_mask = collision_mask
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = detection_radius
	collision.shape = shape
	_area.add_child(collision)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	add_child(_area)


func get_detected_targets() -> Array[Node3D]:
	var valid: Array[Node3D] = []
	for target in _targets:
		if is_instance_valid(target):
			valid.append(target)
	return valid


func _on_body_entered(body: Node3D) -> void:
	if not is_instance_valid(body) or not body.is_in_group(actor_group) or _targets.has(body):
		return
	# Puppy-chapter detection is owned by StealthObserver so cover, crouching,
	# facing and line-of-sight are respected instead of this radius-only area.
	if body.is_in_group("playable_puppy"):
		return
	_targets.append(body)
	target_detected.emit(body)


func _on_body_exited(body: Node3D) -> void:
	if not _targets.has(body):
		return
	_targets.erase(body)
	target_lost.emit(body)
