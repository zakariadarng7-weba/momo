extends Area3D
## Reusable concealment volume for the puppy chapter.
## Place around approved cover such as dense bushes, tall grass or spaces beneath
## obstacles. The puppy is concealed only while moving in sneak mode.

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
			_update_concealment(body as Node3D)
	for puppy in _inside_puppies.duplicate():
		if not is_instance_valid(puppy) or not overlaps_body(puppy):
			_set_hidden(puppy, false)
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
	_set_hidden(body, false)
	_inside_puppies.erase(body)

func _update_concealment(puppy: Node3D) -> void:
	_set_hidden(puppy, puppy.is_in_group("puppy_sneaking"))

func _set_hidden(puppy: Node3D, hidden: bool) -> void:
	if not is_instance_valid(puppy):
		return
	if hidden:
		if not puppy.is_in_group("puppy_hidden"):
			puppy.add_to_group("puppy_hidden")
	else:
		puppy.remove_from_group("puppy_hidden")
