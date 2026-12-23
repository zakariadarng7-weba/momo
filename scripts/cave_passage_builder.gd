extends Node3D
## Standalone cave traversal prototype. Kept unplaced until the original route order is confirmed.
## The cave and its wooden bridge are one connected interior environment.

var _stone_material: StandardMaterial3D
var _dark_stone_material: StandardMaterial3D
var _wood_material: StandardMaterial3D
var _rope_material: StandardMaterial3D
var _rockfall_pieces: Array[RigidBody3D] = []
var _rockfall_used := false

func _ready() -> void:
	_make_materials()
	_build_cave_shell()
	_build_bridge()
	_build_rockfall()
	_add_cave_lighting()

func _make_materials() -> void:
	_stone_material = StandardMaterial3D.new()
	_stone_material.albedo_color = Color(0.24, 0.235, 0.22)
	_stone_material.roughness = 0.98
	_stone_material.metallic = 0.0
	_dark_stone_material = StandardMaterial3D.new()
	_dark_stone_material.albedo_color = Color(0.105, 0.11, 0.115)
	_dark_stone_material.roughness = 1.0
	_wood_material = StandardMaterial3D.new()
	_wood_material.albedo_color = Color(0.24, 0.145, 0.075)
	_wood_material.roughness = 0.92
	_rope_material = StandardMaterial3D.new()
	_rope_material.albedo_color = Color(0.17, 0.12, 0.075)
	_rope_material.roughness = 1.0

func _build_cave_shell() -> void:
	# The shell is a continuous tunnel volume, not a collection of outdoor rock props.
	_add_static_box("CaveLeftWall", Vector3(-7.4, 4.0, -10.0), Vector3(2.2, 9.0, 78.0), _dark_stone_material)
	_add_static_box("CaveRightWall", Vector3(7.4, 4.0, -10.0), Vector3(2.2, 9.0, 78.0), _dark_stone_material)
	_add_static_box("CaveCeilingMass", Vector3(0.0, 10.0, -10.0), Vector3(15.0, 2.4, 78.0), _dark_stone_material)
	_add_static_box("CaveFloorEntry", Vector3(0.0, -0.55, 6.0), Vector3(12.2, 1.1, 32.0), _stone_material)
	_add_static_box("CaveFloorExit", Vector3(0.0, -0.55, -39.0), Vector3(12.2, 1.1, 21.0), _stone_material)

	# Irregular arch ribs and outcroppings break up the silhouette along the tunnel.
	for i in range(6):
		var z := 23.0 - float(i) * 13.0
		_add_static_box("ArchLeft_%02d" % i, Vector3(-5.8, 3.2, z), Vector3(1.7, 7.0, 2.0), _stone_material)
		_add_static_box("ArchRight_%02d" % i, Vector3(5.8, 3.2, z), Vector3(1.7, 7.0, 2.0), _stone_material)
		_add_static_box("ArchCrown_%02d" % i, Vector3(0.0, 7.0, z), Vector3(12.0, 1.8, 2.2), _stone_material)

	for i in range(14):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 20.0 - float(i) * 5.2
		var rock := MeshInstance3D.new()
		rock.name = "NaturalRockOutcrop_%02d" % i
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 1.65
		rock.mesh = mesh
		rock.position = Vector3(side * (5.8 + float(i % 3) * 0.35), 1.0 + float(i % 4) * 0.65, z)
		rock.scale = Vector3(1.5 + float(i % 3) * 0.45, 1.2 + float(i % 2) * 0.5, 2.0)
		rock.material_override = _stone_material
		add_child(rock)

	# Additional ceiling formations create a rough, irregular roof profile.
	for i in range(11):
		var stalactite := MeshInstance3D.new()
		stalactite.name = "CeilingFormation_%02d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = 0.75
		cone.height = 2.2 + float(i % 4) * 0.55
		stalactite.mesh = cone
		stalactite.position = Vector3(sin(float(i) * 1.7) * 4.2, 8.1, 17.0 - float(i) * 5.5)
		stalactite.material_override = _stone_material
		add_child(stalactite)

func _build_bridge() -> void:
	var collapse_root := get_node_or_null("BridgeCollapseSystem") as Node3D
	if collapse_root == null:
		push_error("Cave passage: BridgeCollapseSystem child is missing.")
		return

	# A single wooden bridge spans a deep gap inside this same cave.
	for i in range(16):
		var plank := RigidBody3D.new()
		plank.name = "BridgePlank_%02d" % i
		plank.position = Vector3(0.0, 0.15, -9.4 - float(i) * 1.2)
		plank.mass = 16.0
		plank.freeze = true
		plank.continuous_cd = true
		plank.add_to_group("cave_bridge_piece")
		plank.set_meta("collapse_order", 15 - i)
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(5.5, 0.24, 1.18)
		mesh_instance.mesh = mesh
		mesh_instance.material_override = _wood_material
		plank.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(5.5, 0.24, 1.18)
		collision.shape = shape
		plank.add_child(collision)
		collapse_root.add_child(plank)

	# Side ropes and their posts are fixed to the cave ledges; the walking deck collapses in stages.
	for side in [-1.0, 1.0]:
		_add_cylinder("BridgeRope", Vector3(side * 2.65, 1.45, -18.4), 0.075, 18.0, _rope_material, Vector3(PI * 0.5, 0.0, 0.0))
		for i in range(6):
			var z := -9.4 - float(i) * 3.4
			_add_cylinder("RopePost", Vector3(side * 2.65, 0.85, z), 0.11, 1.6, _wood_material)

func _build_rockfall() -> void:
	var trigger := Area3D.new()
	trigger.name = "RockfallTrigger"
	trigger.position = Vector3(0.0, 1.0, 8.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var trigger_collision := CollisionShape3D.new()
	var trigger_shape := BoxShape3D.new()
	trigger_shape.size = Vector3(10.0, 3.0, 3.0)
	trigger_collision.shape = trigger_shape
	trigger.add_child(trigger_collision)
	trigger.body_entered.connect(_on_rockfall_triggered)
	add_child(trigger)

	for i in range(4):
		var rock := RigidBody3D.new()
		rock.name = "FallingCaveRock_%02d" % i
		rock.position = Vector3(-3.0 + float(i) * 2.0, 8.0 + float(i % 2), 3.0 - float(i) * 2.0)
		rock.mass = 18.0 + float(i) * 5.0
		rock.freeze = true
		rock.add_to_group("cave_rockfall_piece")
		var mesh_instance := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.85 + float(i % 2) * 0.25
		mesh.height = 1.45 + float(i % 3) * 0.25
		mesh_instance.mesh = mesh
		mesh_instance.scale = Vector3(1.2, 0.8, 1.0)
		mesh_instance.material_override = _stone_material
		rock.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.95 + float(i % 2) * 0.25
		collision.shape = shape
		rock.add_child(collision)
		add_child(rock)
		_rockfall_pieces.append(rock)

func _on_rockfall_triggered(body: Node3D) -> void:
	if _rockfall_used or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_rockfall_used = true
	GameManager.set_message("Rocks are falling! Find a way through.")
	for i in range(_rockfall_pieces.size()):
		var rock := _rockfall_pieces[i]
		if not is_instance_valid(rock):
			continue
		rock.freeze = false
		rock.sleeping = false
		rock.apply_central_impulse(Vector3(0.0, -2.0, 0.0) * rock.mass * 0.12)
		await get_tree().create_timer(0.18).timeout

func _add_cave_lighting() -> void:
	var light := OmniLight3D.new()
	light.name = "CaveEntranceBounce"
	light.position = Vector3(0.0, 5.8, 18.0)
	light.light_color = Color(0.56, 0.64, 0.72)
	light.light_energy = 0.65
	light.omni_range = 23.0
	add_child(light)
	var fill := OmniLight3D.new()
	fill.name = "CaveDeepAmbient"
	fill.position = Vector3(0.0, 5.0, -35.0)
	fill.light_color = Color(0.34, 0.43, 0.52)
	fill.light_energy = 0.22
	fill.omni_range = 18.0
	add_child(fill)

func _add_static_box(node_name: String, position_value: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = position_value
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_cylinder(node_name: String, position_value: Vector3, radius: float, height: float, material: Material, rotation_value := Vector3.ZERO) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = position_value
	mesh_instance.rotation = rotation_value
	mesh_instance.material_override = material
	add_child(mesh_instance)
