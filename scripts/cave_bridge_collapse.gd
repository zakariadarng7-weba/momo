extends Node3D
## Progressive bridge failure after the player reaches the far side.
## Bridge planks must be direct children of this node and belong to cave_bridge_piece.

@export var trigger_offset := Vector3(0.0, 1.0, -29.0)
@export var trigger_size := Vector3(5.2, 3.0, 2.4)
@export_range(0.05, 2.0, 0.05) var collapse_delay := 0.35
@export_range(0.05, 1.0, 0.05) var piece_release_interval := 0.22
@export var collapse_impulse := 1.8

var _collapsed := false
var _environmental_obstacles: Node
var _cinematic_director: Node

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
	_environmental_obstacles = Node.new()
	_environmental_obstacles.name = "EnvironmentalObstacles"
	_environmental_obstacles.set_script(load("res://scripts/environmental_obstacles.gd"))
	add_child(_environmental_obstacles)
	_cinematic_director = Node.new()
	_cinematic_director.name = "CinematicDirector"
	_cinematic_director.set_script(load("res://scripts/cinematic_director.gd"))
	add_child(_cinematic_director)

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

	if is_instance_valid(_cinematic_director):
		var focus_point := Vector3.ZERO
		for piece in pieces:
			if is_instance_valid(piece):
				focus_point += piece.global_position
		focus_point /= float(pieces.size())
		await _cinematic_director.play_environmental_beat(body, focus_point, 0.75, 0.045, 4)

	if not is_instance_valid(_environmental_obstacles):
		push_warning("THE LAST PETAL: EnvironmentalObstacles module is unavailable.")
		return
	await _environmental_obstacles.release_rigid_body_sequence(pieces, collapse_impulse, piece_release_interval)
