extends Node
## Staged abduction cinematic. Vehicle and human meshes are temporary proxies
## until final vehicle, character, rig, animation and audio assets are integrated.
var _running := false

func play_abduction(father: CharacterBody3D) -> void:
	if _running or not is_instance_valid(father): return
	_running = true
	var root := get_tree().current_scene
	if not is_instance_valid(root): _running = false; return
	var old_camera := get_viewport().get_camera_3d()
	var mother := get_tree().get_first_node_in_group("player") as CharacterBody3D
	_set_mother_control(mother, false)
	var stage := Node3D.new()
	stage.name = "FatherAbductionStage"
	root.add_child(stage)
	var vehicle := _make_vehicle()
	stage.add_child(vehicle)
	vehicle.global_position = father.global_position + Vector3(0, 0, -24)
	var people: Array[Node3D] = []
	for i in range(2):
		var person := _make_intruder(i)
		stage.add_child(person)
		person.global_position = vehicle.global_position + Vector3(-1.2 + i * 2.4, 0, 1.0)
		people.append(person)
	var camera := Camera3D.new()
	camera.fov = 43.0
	stage.add_child(camera)
	camera.global_position = father.global_position + Vector3(5.8, 3.0, 8.5)
	camera.look_at(father.global_position + Vector3(0, 0.6, -1.0))
	camera.current = true
	var bars := _make_letterbox()
	stage.add_child(bars)
	var approach := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	approach.tween_property(vehicle, "global_position", father.global_position + Vector3(0, 0, -6), 2.8)
	await approach.finished
	# The doors open only after the vehicle has fully stopped beside the father.
	var left_door := vehicle.get_node_or_null("LeftDoor") as Node3D
	var right_door := vehicle.get_node_or_null("RightDoor") as Node3D
	if is_instance_valid(left_door) and is_instance_valid(right_door):
		var doors := create_tween().set_parallel(true)
		doors.set_trans(Tween.TRANS_CUBIC)
		doors.set_ease(Tween.EASE_OUT)
		doors.tween_property(left_door, "rotation:y", -1.05, 0.55)
		doors.tween_property(right_door, "rotation:y", 1.05, 0.55)
		await doors.finished
	if not is_instance_valid(father): _finish(stage, old_camera); return
	camera.global_position = father.global_position + Vector3(4.2, 2.0, 5.4)
	camera.look_at(father.global_position + Vector3(0, 0.5, -1.0))
	for i in range(people.size()):
		var target := father.global_position + Vector3(-0.9 + i * 1.8, 0, 0.2)
		var move := create_tween()
		move.tween_property(people[i], "global_position", target, 1.2)
		await move.finished
	var recoil := create_tween()
	recoil.tween_property(father, "position", father.position + Vector3(0, 0, 1.4), 0.4)
	await recoil.finished
	# Black cut implies restraint; no graphic violence is shown.
	var overlay := CanvasLayer.new()
	overlay.layer = 120
	stage.add_child(overlay)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(black)
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(father):
		father.visible = false
		father.collision_layer = 0
		father.collision_mask = 0
		father.set_physics_process(false)
	vehicle.global_position = father.global_position + Vector3(0, 0, -6)
	var depart := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	depart.tween_property(vehicle, "global_position", vehicle.global_position + Vector3(0, 0, -36), 2.5)
	await depart.finished
	await get_tree().create_timer(0.4).timeout
	_finish(stage, old_camera)

func _finish(stage: Node3D, old_camera: Camera3D) -> void:
	if is_instance_valid(old_camera):
		old_camera.current = true
	var mother := get_tree().get_first_node_in_group("player") as CharacterBody3D
	_set_mother_control(mother, true)
	if is_instance_valid(stage):
		stage.queue_free()
	_running = false

func _set_mother_control(mother: CharacterBody3D, enabled: bool) -> void:
	if is_instance_valid(mother) and mother.has_method("set_control_enabled"):
		mother.call("set_control_enabled", enabled)

func _make_vehicle() -> Node3D:
	var car := Node3D.new()
	car.name = "LargeDarkVehicle"
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.045, 0.06, 0.07)
	paint.metallic = 0.35
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(3.2, 1.35, 6.2)
	body.mesh = body_mesh
	body.position.y = 1.0
	body.material_override = paint
	car.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(2.75, 1.05, 2.7)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 2.0, -0.35)
	cabin.material_override = paint
	car.add_child(cabin)
	# Hinged side doors are readable silhouettes in the wide vehicle shot.
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "LeftDoor" if side < 0.0 else "RightDoor"
		hinge.position = Vector3(side * 1.48, 1.55, 0.25)
		car.add_child(hinge)
		var panel := MeshInstance3D.new()
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(0.08, 1.15, 1.55)
		panel.mesh = panel_mesh
		panel.position = Vector3(side * 0.36, 0.0, 0.72)
		panel.material_override = paint
		hinge.add_child(panel)
	for x in [-1.62, 1.62]:
		for z in [-1.95, 1.95]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.48
			wm.bottom_radius = 0.48
			wm.height = 0.28
			wheel.mesh = wm
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, 0.52, z)
			car.add_child(wheel)
	# Dim, warm headlamps give the approach a visible focal point in the forest.
	for side in [-1.0, 1.0]:
		var lamp := SpotLight3D.new()
		lamp.light_color = Color(1.0, 0.82, 0.58)
		lamp.light_energy = 1.5
		lamp.spot_range = 19.0
		lamp.spot_angle = 28.0
		lamp.position = Vector3(side * 1.0, 1.25, -3.12)
		lamp.rotation.y = PI
		car.add_child(lamp)
	return car

func _make_intruder(index: int) -> Node3D:
	var person := Node3D.new()
	person.name = "Intruder_%02d" % index
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.018, 0.022, 0.027)
	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.32
	tm.height = 1.15
	torso.mesh = tm
	torso.position.y = 1.05
	torso.material_override = dark
	person.add_child(torso)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.22
	head.mesh = hm
	head.position.y = 1.82
	head.material_override = dark
	person.add_child(head)
	return person

func _make_letterbox() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 110
	var top := ColorRect.new()
	top.color = Color.BLACK
	top.anchor_right = 1.0
	top.offset_bottom = 48.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(top)
	var bottom := ColorRect.new()
	bottom.color = Color.BLACK
	bottom.anchor_top = 1.0
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -48.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bottom)
	return layer
