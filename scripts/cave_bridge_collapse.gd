extends Node3D

@export var collapse_delay := 0.28
@export var collapse_impulse := 1.8
var _collapsed := false

func _ready() -> void:
	var trigger := Area3D.new()
	trigger.name = "FarSideCollapseTrigger"
	trigger.position = Vector3(0, 1.0, -4.45)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.8, 3.0, 1.6)
	collision.shape = shape
	trigger.add_child(collision)
	trigger.body_entered.connect(_on_body_entered)
	add_child(trigger)

func _on_body_entered(body: Node3D) -> void:
	if _collapsed or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_collapsed = true
	GameManager.set_message("The cave bridge collapses behind you.")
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
	# The bridge may be removed during the delay (for example, on a scene change).
	if not is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var released_piece_count := 0
	for piece in get_tree().get_nodes_in_group("cave_bridge_piece"):
		if not is_instance_valid(piece) or piece.is_queued_for_deletion() or piece.get_parent() != self:
			continue
		if piece is RigidBody3D:
			var rigid_piece := piece as RigidBody3D
			rigid_piece.freeze = false
			rigid_piece.sleeping = false
			var impulse := Vector3(rng.randf_range(-0.35, 0.35), -1.2, rng.randf_range(-0.35, 0.35)).normalized()
			rigid_piece.apply_central_impulse(impulse * collapse_impulse * rigid_piece.mass * 0.08)
			rigid_piece.apply_torque_impulse(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 0.9)
			released_piece_count += 1
	if released_piece_count == 0:
		push_warning("THE LAST PETAL: cave bridge collapse trigger found no direct-child bridge pieces.")
