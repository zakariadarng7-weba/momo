extends Node3D

signal petal_fall_started(petal_number: int)
signal petal_fall_completed(petal_number: int)
signal final_petal_fallen
## Twelve-petal story flower. Progress is event-driven and starts only after
## the puppy handoff; every lost petal gets a deliberate cinematic beat.

@export_range(12, 12, 1) var petal_count := 12
@export var petal_drop_duration := 1.65
@export var petal_drop_distance := 1.05
@export var shake_strength := 0.055

var _petal_pivots: Array[Node3D] = []
var _applied_progress := 0
var _target_progress := 0
var _drop_in_progress := false
var _camera_tween: Tween
var _active_camera: Camera3D
var _camera_rest_rotation := Vector3.ZERO
var _final_petal_signal_emitted := false

func _ready() -> void:
	_build_petals()
	# Restored progress is shown silently; only a new milestone gets a cinematic.
	var restored_progress := clampi(GameManager.flower_progress, 0, petal_count)
	for index in range(restored_progress):
		_petal_pivots[index].hide()
	_applied_progress = restored_progress
	_target_progress = restored_progress
	if restored_progress >= petal_count:
		call_deferred("_emit_final_petal_fallen")
	if not GameManager.flower_progress_changed.is_connected(_on_flower_progress_changed):
		GameManager.flower_progress_changed.connect(_on_flower_progress_changed)

func _exit_tree() -> void:
	if GameManager.flower_progress_changed.is_connected(_on_flower_progress_changed):
		GameManager.flower_progress_changed.disconnect(_on_flower_progress_changed)

func _build_petals() -> void:
	# Prefer the twelve authored Blender petal meshes when they are clearly named.
	# This lets the real flower model drive the fall animation instead of layering
	# a second procedural flower over it.
	var authored_petals: Array[Node3D] = []
	_collect_authored_petals(self, authored_petals)
	if authored_petals.size() == petal_count:
		authored_petals.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.name.naturalcasecmp_to(b.name) < 0)
		_petal_pivots = authored_petals
		return

	# Never leave a partial authored set visible beneath the complete fallback
	# rig. A model with (for example) eight named petals would otherwise render
	# eight static petals plus twelve animated ones.
	for authored_petal in authored_petals:
		authored_petal.hide()

	var bloom := _find_bloom_node(self)
	var bloom_position := bloom.position if is_instance_valid(bloom) else Vector3(0.0, 0.76, 0.0)
	for index in range(petal_count):
		var pivot := Node3D.new()
		pivot.name = "PetalPivot_%02d" % index
		pivot.position = bloom_position
		pivot.rotation.y = TAU * float(index) / float(petal_count)
		add_child(pivot)

		var petal := MeshInstance3D.new()
		petal.name = "Petal"
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.12
		petal.mesh = mesh
		petal.scale = Vector3(1.0, 0.72, 2.1)
		petal.position = Vector3(0.0, 0.015, -0.17)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.78, 0.055, 0.12)
		material.roughness = 0.62
		material.metallic = 0.0
		petal.material_override = material
		pivot.add_child(petal)
		_petal_pivots.append(pivot)

func _collect_authored_petals(parent: Node, found: Array[Node3D]) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D and child.name.to_lower().contains("petal"):
			found.append(child as Node3D)
		_collect_authored_petals(child, found)

func _find_bloom_node(parent: Node) -> Node3D:
	for child in parent.get_children():
		if child.name.to_lower() == "bloom" and child is Node3D:
			return child as Node3D
		var nested := _find_bloom_node(child)
		if is_instance_valid(nested):
			return nested
	return null

func _on_flower_progress_changed(progress: int) -> void:
	_apply_saved_progress(progress)

func _apply_saved_progress(progress: int) -> void:
	var target := mini(maxi(progress, 0), petal_count)
	_target_progress = maxi(_target_progress, target)
	_process_next_petal()

## Only one petal may be in its cinematic fall at a time. If several saved
## milestones arrive close together, they are queued and played in order.
func _process_next_petal() -> void:
	if _drop_in_progress or _applied_progress >= _target_progress:
		return
	var index := _applied_progress
	_applied_progress += 1
	_drop_in_progress = true
	_drop_petal(index)

func _drop_petal(index: int) -> void:
	if index < 0 or index >= _petal_pivots.size():
		_on_petal_drop_finished(index, null)
		return
	var pivot := _petal_pivots[index]
	if not is_instance_valid(pivot):
		_on_petal_drop_finished(index, pivot)
		return

	petal_fall_started.emit(index + 1)
	# Each milestone escalates the danger score/music and briefly shakes the camera.
	if is_instance_valid(AudioDirector) and AudioDirector.has_method("on_petal_fall"):
		AudioDirector.on_petal_fall(index + 1, petal_count)
	_spawn_fall_flash(pivot.global_position)
	_shake_camera(index)

	var tween := create_tween()
	tween.tween_interval(0.14)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(pivot, "position:y", pivot.position.y - petal_drop_distance, petal_drop_duration)
	tween.tween_property(pivot, "position:x", pivot.position.x + randf_range(-0.24, 0.24), petal_drop_duration)
	tween.tween_property(pivot, "rotation:x", randf_range(-1.1, 1.1), petal_drop_duration)
	tween.tween_property(pivot, "rotation:z", randf_range(-1.35, 1.35), petal_drop_duration)
	tween.tween_property(pivot, "scale", Vector3.ZERO, petal_drop_duration)
	tween.set_parallel(false)
	tween.tween_callback(_on_petal_drop_finished.bind(index, pivot))

func _on_petal_drop_finished(index: int, pivot: Node3D) -> void:
	if is_instance_valid(pivot):
		pivot.hide()
	_drop_in_progress = false
	petal_fall_completed.emit(index + 1)
	if index == petal_count - 1:
		_emit_final_petal_fallen()
		return
	_process_next_petal()

func _emit_final_petal_fallen() -> void:
	if _final_petal_signal_emitted:
		return
	_final_petal_signal_emitted = true
	final_petal_fallen.emit()

func _spawn_fall_flash(world_position: Vector3) -> void:
	var flash := OmniLight3D.new()
	flash.name = "PetalFallFlash"
	flash.light_color = Color(1.0, 0.18, 0.12)
	flash.light_energy = 1.25
	flash.omni_range = 3.5
	flash.position = to_local(world_position)
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.42)
	tween.tween_callback(flash.queue_free)

func _shake_camera(index: int) -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	if is_instance_valid(_camera_tween):
		_camera_tween.kill()
		if is_instance_valid(_active_camera):
			_active_camera.rotation = _camera_rest_rotation
	_active_camera = camera
	_camera_rest_rotation = camera.rotation
	var escalation := 1.0 + float(index) / float(maxi(petal_count - 1, 1)) * 0.8
	var offset := Vector3(
		randf_range(-shake_strength, shake_strength),
		randf_range(-shake_strength, shake_strength),
		randf_range(-shake_strength, shake_strength)
	) * escalation
	_camera_tween = create_tween()
	_camera_tween.tween_property(camera, "rotation", _camera_rest_rotation + offset, 0.07)
	_camera_tween.tween_property(camera, "rotation", _camera_rest_rotation - offset * 0.45, 0.09)
	_camera_tween.tween_property(camera, "rotation", _camera_rest_rotation, 0.16)
