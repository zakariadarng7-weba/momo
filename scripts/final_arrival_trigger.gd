extends Area3D
## Attach this to an Area3D at the authored final-arrival location.
## Add a CollisionShape3D and configure the Area3D collision mask so it detects
## the playable puppy. The trigger does not choose or invent the final location.

var _has_fired := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if _has_fired or not is_instance_valid(body):
		return
	# The mother is removed from the player group during the capture handoff;
	# only the witness puppy should activate this after control has transferred.
	if not body.is_in_group("player") or not body.is_in_group("playable_puppy"):
		return
	if GameManager.story_phase != GameManager.StoryPhase.PUPPY_JOURNEY:
		return

	var scene_node: Node = self
	while is_instance_valid(scene_node):
		if scene_node.has_method("notify_puppy_arrived_too_late"):
			_has_fired = true
			set_deferred("monitoring", false)
			scene_node.notify_puppy_arrived_too_late()
			return
		scene_node = scene_node.get_parent()

	push_warning("THE LAST PETAL: final arrival trigger could not find notify_puppy_arrived_too_late() on its scene ancestors.")
