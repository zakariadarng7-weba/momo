extends Node3D
## Progressive bridge failure after the player reaches the far side.
## Bridge planks must be direct children of this node and belong to cave_bridge_piece.

@export var trigger_offset := Vector3(0.0, 1.0, -29.0)
@export var trigger_size := Vector3(5.2, 3.0, 2.4)
@export_range(0.05, 2.0, 0.05) var collapse_delay := 0.35
@export_range(0.05, 1.0, 0.05) var piece_release_interval := 0.22
@export var collapse_impulse := 1.8

var _collapsed := false

func _ready() -> void:
	var trigger := Area3D.new()
	trigger.name = "FarSideCollapseTrigger"
	trigger.position = trigger_offset
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = trigger_size
	collision.shape = shape
	trigger.add_child(collision)
	trigger.body_entered.connect(_on_body_entered)
	add_child(trigger)

func _on_body_entered(body: Node3D) -> void:
	if _collapsed or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_collapsed = true
	GameManager.set_message("The wooden bridge begins to collapse behind you.")
	var collapse_sound := AudioStreamPlayer3D.new()
	collapse_sound.name = "BridgeCollapseSound"
	var sound := load("res://music/freesound_community-falling-rock-105396.mp3") as AudioStreamMP3
	if sound != null:
		collapse_sound.stream = sound
		collapse_sound.volume_db = -5.0
		collapse_sound.unit_size = 10.0
		collapse_sound.max_distance = 45.0
		add_child(collapse_sound)
		collapse_sound.play()

	await get_tree().create_timer(collapse_delay).timeout
	if not is_inside_tree():
		return

	var pieces: Array[Node3D] = []
	for piece in get_tree().get_nodes_in_group("cave_bridge_piece"):
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and piece.get_parent() == self:
			pieces.append(piece as Node3D)
	pieces.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return int(a.get_meta("collapse_order", 0)) < int(b.get_meta("collapse_order", 0))
	)

	if pieces.is_empty():
		push_warning("THE LAST PETAL: cave bridge collapse trigger found no direct-child bridge pieces.")
		return

	for piece in pieces:
		if not is_inside_tree():
			return
		if not is_instance_valid(piece) or not (piece is RigidBody3D):
			continue
		var rigid_piece := piece as RigidBody3D
		rigid_piece.freeze = false
		rigid_piece.sleeping = false
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var impulse := Vector3(rng.randf_range(-0.35, 0.35), -1.2, rng.randf_range(-0.35, 0.35)).normalized()
		rigid_piece.apply_central_impulse(impulse * collapse_impulse * rigid_piece.mass * 0.08)
		rigid_piece.apply_torque_impulse(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.9)
		await get_tree().create_timer(piece_release_interval).timeout
