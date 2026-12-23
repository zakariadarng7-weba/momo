extends Node
## Optional authoring helper for a strictly ordered chain of scent clues.
## Assign existing ScentMarker node paths in the order confirmed by the story source.
## This script does not create clues, choose locations, or define narrative chronology.

signal sequence_advanced(completed_index: int, next_marker: Node3D)
signal sequence_completed

@export var marker_paths: Array[NodePath] = []

var _markers: Array[Node3D] = []
var _current_index := 0
var _initialized := false

func _ready() -> void:
	call_deferred("_initialize_sequence")

func _initialize_sequence() -> void:
	_markers.clear()
	for marker_path in marker_paths:
		var marker := get_node_or_null(marker_path) as Node3D
		if not is_instance_valid(marker) or not marker.has_method("set_scent_available") or not marker.has_method("reset_scent_discovery"):
			push_warning("Scent sequence entry is missing or is not a ScentMarker: %s" % marker_path)
			continue
		_markers.append(marker)
		marker.call("set_scent_available", false)
		if marker.has_signal("scent_discovered"):
			var callback := Callable(self, "_on_marker_discovered").bind(_markers.size() - 1)
			if not marker.is_connected("scent_discovered", callback):
				marker.connect("scent_discovered", callback)
	_initialized = true
	_current_index = 0
	if not _markers.is_empty():
		_markers[0].call("set_scent_available", true)
	else:
		push_warning("Scent sequence has no valid marker paths.")

func _on_marker_discovered(marker: Node3D, marker_index: int) -> void:
	if not _initialized or marker_index != _current_index or _current_index >= _markers.size():
		return
	if marker != _markers[_current_index]:
		return
	_current_index += 1
	if _current_index >= _markers.size():
		sequence_completed.emit()
		return
	var next_marker := _markers[_current_index]
	next_marker.call("set_scent_available", true)
	sequence_advanced.emit(_current_index - 1, next_marker)

func reset_sequence() -> void:
	if not _initialized:
		return
	_current_index = 0
	for marker in _markers:
		marker.call("reset_scent_discovery")
		marker.call("set_scent_available", false)
	if not _markers.is_empty():
		_markers[0].call("set_scent_available", true)

func get_current_marker_index() -> int:
	return _current_index
