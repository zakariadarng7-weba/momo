extends SceneTree
## Runtime regression test for overlapping puppy concealment volumes.

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var world := Node3D.new()
	world.name = "StealthCoverTestWorld"
	root.add_child(world)

	var puppy := CharacterBody3D.new()
	puppy.name = "TestPuppy"
	puppy.add_to_group("playable_puppy")
	puppy.add_to_group("puppy_sneaking")
	puppy.collision_layer = 1
	puppy.collision_mask = 1
	var puppy_collision := CollisionShape3D.new()
	var puppy_shape := CapsuleShape3D.new()
	puppy_shape.radius = 0.3
	puppy_shape.height = 0.8
	puppy_collision.shape = puppy_shape
	puppy.add_child(puppy_collision)
	world.add_child(puppy)

	var first_cover := _make_cover("FirstCover", Vector3.ZERO)
	var second_cover := _make_cover("SecondCover", Vector3(1.0, 0.0, 0.0))
	world.add_child(first_cover)
	world.add_child(second_cover)

	await _settle_physics()
	_check(puppy.is_in_group("puppy_hidden"), "Puppy is concealed while sneaking inside overlapping cover.")

	puppy.global_position.x = 1.5
	await _settle_physics()
	_check(puppy.is_in_group("puppy_hidden"), "Leaving the first cover does not reveal puppy while still inside second cover.")
	_check(_cover_sources(puppy).size() == 1, "Only the remaining cover source is registered after leaving first cover.")

	puppy.remove_from_group("puppy_sneaking")
	await _wait_for_cover_refresh()
	_check(not puppy.is_in_group("puppy_hidden"), "Standing up removes concealment even while inside cover.")

	puppy.add_to_group("puppy_sneaking")
	await _wait_for_cover_refresh()
	_check(puppy.is_in_group("puppy_hidden"), "Sneaking again inside remaining cover restores concealment.")

	second_cover.free()
	_check(not puppy.is_in_group("puppy_hidden"), "Removing the final cover volume clears concealment.")

	if failures.is_empty():
		print("PUPPY_STEALTH_COVER_TEST: PASS (6 assertions)")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("PUPPY_STEALTH_COVER_TEST: FAIL (%d assertions)" % failures.size())
		quit(1)

func _make_cover(node_name: String, position: Vector3) -> Area3D:
	var cover := Area3D.new()
	cover.name = node_name
	cover.collision_layer = 0
	cover.collision_mask = 1
	cover.set_script(load("res://scripts/puppy_stealth_zone.gd"))
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 3.0, 2.0)
	collision.shape = shape
	cover.add_child(collision)
	cover.position = position
	return cover

func _cover_sources(puppy: Node3D) -> Array:
	if not puppy.has_meta("stealth_cover_sources"):
		return []
	var sources: Variant = puppy.get_meta("stealth_cover_sources")
	return sources if sources is Array else []

func _settle_physics() -> void:
	for _frame in range(3):
		await physics_frame
		await process_frame

func _wait_for_cover_refresh() -> void:
	for _frame in range(12):
		await process_frame

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
