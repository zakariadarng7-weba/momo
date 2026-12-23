extends Area3D
## Reusable concealment volume for the puppy chapter.
## Place around approved cover such as dense bushes, tall grass or spaces beneath
## obstacles. The puppy is concealed only while moving in sneak mode.
##
## Cover ownership is tracked per Area3D instance so overlapping cover volumes
## cannot accidentally reveal a puppy when it exits only one of them.

@export var concealment_label := "cover"
@export_range(0.05, 0.5, 0.05) var refresh_interval := 0.12

var _refresh_elapsed := 0.0
var _inside_puppies: Array[Node3D] = []

func _ready() -> void:
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < refresh_interval:
		return
	_refresh_elapsed = 0.0
	for body in get_overlapping_bodies():
		if body is Node3D and body.is_in_group("playable_puppy"):
			var puppy := body as Node3D
			if not _inside_puppies.has(puppy):
				_inside_puppies.append(puppy)
			_update_concealment(puppy)
	for puppy in _inside_puppies.duplicate():
		if not is_instance_valid(puppy):
			_inside_puppies.erase(puppy)
		elif not overlaps_body(puppy):
			_set_cover_source(puppy, false)
			_inside_puppies.erase(puppy)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("playable_puppy"):
		return
	if not _inside_puppies.has(body):
		_inside_puppies.append(body)
	_update_concealment(body)

func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("playable_puppy"):
		return
	_set_cover_source(body, false)
	_inside_puppies.erase(body)

func _update_concealment(puppy: Node3D) -> void:
	_set_cover_source(puppy, true)

## Store the IDs of every cover volume currently containing this puppy.
## Removing one source must not cancel concealment supplied by another volume.
func _set_cover_source(puppy: Node3D, active: bool) -> void:
	if not is_instance_valid(puppy):
		return
	var sources: Array = []
	if puppy.has_meta("stealth_cover_sources"):
		var stored_sources: Variant = puppy.get_meta("stealth_cover_sources")
		if stored_sources is Array:
			sources = stored_sources.duplicate()
	var source_id := get_instance_id()
	if active:
		if not sources.has(source_id):
			sources.append(source_id)
	else:
		sources.erase(source_id)
	puppy.set_meta("stealth_cover_sources", sources)
	var hidden := puppy.is_in_group("puppy_sneaking") and not sources.is_empty()
	if hidden:
		if not puppy.is_in_group("puppy_hidden"):
			puppy.add_to_group("puppy_hidden")
	else:
		puppy.remove_from_group("puppy_hidden")

func _exit_tree() -> void:
	for puppy in _inside_puppies:
		if is_instance_valid(puppy):
			_set_cover_source(puppy, false)
	_inside_puppies.clear()
