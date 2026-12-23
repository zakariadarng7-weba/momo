extends Node
## Coordinates the final reveal only after the witness puppy arrives too late
## and the twelfth petal's fall animation has completed.
##
## Author the mother_fate_silhouette as a distant, readable silhouette. Its
## animation should imply the gang's beheading without showing graphic detail.

@export var puppy: Node3D
@export var flower_progress_node: Node
@export var mother_fate_silhouette: Node3D
@export var reveal_camera: Camera3D
@export var reveal_audio: AudioStreamPlayer
@export_range(0.4, 6.0, 0.1) var silhouette_hold_seconds := 1.8
@export_range(0.5, 5.0, 0.1) var eye_change_seconds := 2.4
@export var red_eye_color := Color(0.82, 0.015, 0.025, 1.0)

var _puppy_arrived_too_late := false
var _final_petal_animation_finished := false
var _reveal_started := false

func _ready() -> void:
	if is_instance_valid(mother_fate_silhouette):
		mother_fate_silhouette.hide()
	if is_instance_valid(flower_progress_node):
		if flower_progress_node.has_signal("final_petal_fallen"):
			var callback := Callable(self, "_on_final_petal_fallen")
			if not flower_progress_node.is_connected("final_petal_fallen", callback):
				flower_progress_node.connect("final_petal_fallen", callback)
		if GameManager.flower_progress >= GameManager.FLOWER_PETAL_COUNT:
			_final_petal_animation_finished = true

## Call this only from the authored final-location arrival trigger.
func notify_puppy_arrived_too_late() -> void:
	_puppy_arrived_too_late = true
	_try_start_final_reveal()

func _on_final_petal_fallen() -> void:
	_final_petal_animation_finished = true
	_try_start_final_reveal()

func _try_start_final_reveal() -> void:
	if _reveal_started or not _puppy_arrived_too_late or not _final_petal_animation_finished:
		return
	if not is_instance_valid(puppy):
		push_warning("THE LAST PETAL: final reveal has no witness puppy reference.")
		return
	_reveal_started = true
	_play_final_reveal()

func _play_final_reveal() -> void:
	if is_instance_valid(reveal_camera):
		reveal_camera.current = true
	if is_instance_valid(mother_fate_silhouette):
		mother_fate_silhouette.show()
	if is_instance_valid(reveal_audio):
		reveal_audio.play()

	# Hold on the distant, non-graphic silhouette so the puppy understands
	# what happened; the act itself must remain obscured/off-screen.
	await get_tree().create_timer(silhouette_hold_seconds).timeout
	if is_instance_valid(mother_fate_silhouette):
		mother_fate_silhouette.hide()

	# Red eyes are a reaction to witnessing his mother's beheading, not a
	# random power-up. The gradual change lands after the fate is understood.
	await _turn_witness_eyes_red()
	if GameManager.story_phase == GameManager.StoryPhase.PUPPY_JOURNEY:
		GameManager.advance_story_phase(GameManager.StoryPhase.ENDING)

func _turn_witness_eyes_red() -> void:
	var eye_meshes: Array[MeshInstance3D] = []
	_collect_eye_meshes(puppy, eye_meshes)
	if eye_meshes.is_empty():
		push_warning("THE LAST PETAL: no EyeLeft/EyeRight meshes found; add named eye meshes to the puppy rig.")
		return

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	for eye in eye_meshes:
		var source_material := eye.material_override
		if source_material == null and eye.mesh != null and eye.mesh.get_surface_count() > 0:
			source_material = eye.mesh.surface_get_material(0)
		if source_material is StandardMaterial3D:
			var red_material := source_material.duplicate() as StandardMaterial3D
			eye.material_override = red_material
			red_material.emission_enabled = true
			red_material.emission = red_eye_color
			red_material.emission_energy_multiplier = 0.0
			tween.tween_property(red_material, "albedo_color", red_eye_color, eye_change_seconds)
			tween.tween_property(red_material, "emission_energy_multiplier", 1.6, eye_change_seconds)
	await tween.finished

func _collect_eye_meshes(parent: Node, found: Array[MeshInstance3D]) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D and (child.name == "EyeLeft" or child.name == "EyeRight" or child.name.to_lower().contains("eye")):
			found.append(child as MeshInstance3D)
		_collect_eye_meshes(child, found)
