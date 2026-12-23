extends Node3D
## Visual receiver for persisted, story-driven petal milestones.
## The default count is a configurable art placeholder until the original petal count is confirmed.

@export_range(1, 12, 1) var petal_count := 6
@export var petal_drop_duration := 1.15
@export var petal_drop_distance := 0.85

var _petal_pivots: Array[Node3D] = []
var _applied_progress := 0

func _ready() -> void:
	_build_petals()
	if not GameManager.flower_progress_changed.is_connected(_on_flower_progress_changed):
		GameManager.flower_progress_changed.connect(_on_flower_progress_changed)
	_apply_saved_progress(GameManager.flower_progress)

func _exit_tree() -> void:
	if GameManager.flower_progress_changed.is_connected(_on_flower_progress_changed):
		GameManager.flower_progress_changed.disconnect(_on_flower_progress_changed)

func _build_petals() -> void:
	var bloom := get_node_or_null("Bloom") as Node3D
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
		petal.material_override = material
		pivot.add_child(petal)
		_petal_pivots.append(pivot)

func _on_flower_progress_changed(progress: int) -> void:
	_apply_saved_progress(progress)

func _apply_saved_progress(progress: int) -> void:
	var target := mini(maxi(progress, 0), _petal_pivots.size())
	while _applied_progress < target:
		_drop_petal(_applied_progress)
		_applied_progress += 1

func _drop_petal(index: int) -> void:
	if index < 0 or index >= _petal_pivots.size():
		return
	var pivot := _petal_pivots[index]
	if not is_instance_valid(pivot):
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(pivot, "position:y", pivot.position.y - petal_drop_distance, petal_drop_duration)
	tween.tween_property(pivot, "rotation:x", randf_range(-0.7, 0.7), petal_drop_duration)
	tween.tween_property(pivot, "rotation:z", randf_range(-0.9, 0.9), petal_drop_duration)
	tween.tween_property(pivot, "scale", Vector3.ZERO, petal_drop_duration)
	tween.set_parallel(false)
	tween.tween_callback(pivot.hide)
