extends Node
## Shared raycast-based interaction for both playable dog controllers.

@export var actor: CharacterBody3D
@export var view_camera: Camera3D
@export_range(0.5, 10.0, 0.1) var interaction_distance := 3.2

func get_target() -> Node:
	if not is_instance_valid(actor) or not is_instance_valid(view_camera):
		return null
	if not actor.is_inside_tree() or actor.get_world_3d() == null:
		return null
	var from := view_camera.global_position
	var to := from + -view_camera.global_transform.basis.z * interaction_distance
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [actor]
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Variant = hit.get("collider")
		if collider is Node and collider.has_method("interact"):
			return collider as Node
	return null


func interact_with(target: Node) -> bool:
	if not is_instance_valid(actor) or not is_instance_valid(target):
		return false
	if not target.has_method("interact"):
		return false
	target.interact(actor)
	return true


func get_interaction_label(target: Node) -> String:
	if not is_instance_valid(target):
		return ""
	if target.has_method("get_interaction_label"):
		return str(target.get_interaction_label())
	return "INTERACT"
