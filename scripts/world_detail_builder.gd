extends Node3D

# Additional authored blockout set: a small hillside settlement and a traversable cave interior.
# Geometry is procedural placeholder art; replace with optimized authored meshes before release.

func _ready() -> void:
	_build_village()

func _build_village() -> void:
	var village := Node3D.new()
	village.name = "HillsideVillage_Blockout"
	village.position = Vector3(29.0, 0.0, -48.0)
	add_child(village)

	var dirt := _material(Color(0.25, 0.19, 0.12))
	var plaster_a := _material(Color(0.58, 0.47, 0.34))
	var plaster_b := _material(Color(0.43, 0.39, 0.31))
	var roof := _material(Color(0.19, 0.13, 0.10))
	var wood := _material(Color(0.20, 0.12, 0.075))
	var glass := _material(Color(0.13, 0.22, 0.23), 0.25)
	var stone := _material(Color(0.31, 0.30, 0.26))

	# Main dirt lane and a small central gathering square.
	_box(village, Vector3(0, -0.08, 0), Vector3(22, 0.16, 62), dirt, false)
	_box(village, Vector3(0, -0.02, -4), Vector3(19, 0.12, 17), stone, false)

	var house_positions := [
		Vector3(-8.0, 0, 8.0), Vector3(7.0, 0, 10.0),
		Vector3(-9.0, 0, -5.0), Vector3(8.0, 0, -7.0),
		Vector3(-7.0, 0, -20.0), Vector3(7.0, 0, -23.0)
	]
	for i in range(house_positions.size()):
		_build_house(village, house_positions[i], i, plaster_a if i % 2 == 0 else plaster_b, roof, wood, glass)

	# A modest market shelter beside the square.
	_box(village, Vector3(0, 2.0, -5.5), Vector3(7.0, 0.22, 4.0), roof, true)
	for x in [-3.1, 3.1]:
		for z in [-7.0, -4.0]:
			_box(village, Vector3(x, 1.0, z), Vector3(0.18, 2.0, 0.18), wood, true)
	_box(village, Vector3(0, 0.85, -5.5), Vector3(5.8, 0.18, 2.5), wood, false)

	# Stone well, bucket and timber fence sections.
	var well := _cylinder(village, Vector3(0, 0.42, -1.0), 1.15, 0.85, stone)
	well.name = "VillageWell"
	_cylinder(village, Vector3(0, 0.92, -1.0), 0.82, 0.10, _material(Color(0.07, 0.12, 0.14)))
	for side in [-1.0, 1.0]:
		_box(village, Vector3(side * 1.0, 1.65, -1.0), Vector3(0.14, 1.6, 0.14), wood, true)
	_box(village, Vector3(0, 2.35, -1.0), Vector3(2.2, 0.16, 0.18), wood, true)
	for z in [15.0, 17.0, 19.0, 21.0]:
		_box(village, Vector3(-11.0, 0.55, z), Vector3(0.15, 1.1, 0.15), wood, true)
	_box(village, Vector3(-11.0, 0.85, 18.0), Vector3(0.15, 0.12, 7.0), wood, true)

	# Warm practical lights around the square and lane.
	for point in [Vector3(-5, 2.8, -3), Vector3(5, 2.8, -3), Vector3(0, 2.8, 13)]:
		var lamp := OmniLight3D.new()
		lamp.position = point
		lamp.light_color = Color(1.0, 0.62, 0.30)
		lamp.light_energy = 0.65
		lamp.omni_range = 8.0
		village.add_child(lamp)

func _build_house(parent: Node3D, origin: Vector3, index: int, wall_mat: Material, roof_mat: Material, wood_mat: Material, glass_mat: Material) -> void:
	var house := Node3D.new()
	house.name = "VillageHouse_%02d" % (index + 1)
	house.position = origin
	parent.add_child(house)

	# Walkable house shell with real openings, collision and simple furnished interiors.
	_box(house, Vector3(0, 0.02, 0), Vector3(4.85, 0.14, 4.05), _material(Color(0.24, 0.19, 0.13)), true)
	_box(house, Vector3(0, 1.55, 2.04), Vector3(5.0, 3.1, 0.12), wall_mat, true)
	_box(house, Vector3(-1.675, 1.55, -2.04), Vector3(1.65, 3.1, 0.12), wall_mat, true)
	_box(house, Vector3(1.675, 1.55, -2.04), Vector3(1.65, 3.1, 0.12), wall_mat, true)
	_box(house, Vector3(0, 2.78, -2.04), Vector3(1.7, 0.64, 0.12), wall_mat, true)
	for side in [-1.0, 1.0]:
		_box(house, Vector3(side * 2.44, 0.78, 0), Vector3(0.12, 1.56, 4.2), wall_mat, true)
		_box(house, Vector3(side * 2.44, 2.72, 0), Vector3(0.12, 0.76, 4.2), wall_mat, true)
		_box(house, Vector3(side * 2.44, 1.95, -1.55), Vector3(0.12, 0.78, 1.1), wall_mat, true)
		_box(house, Vector3(side * 2.44, 1.95, 1.55), Vector3(0.12, 0.78, 1.1), wall_mat, true)
		_box(house, Vector3(side * 2.37, 1.95, 0), Vector3(0.035, 0.68, 1.0), glass_mat, false)
		_box(house, Vector3(side * 2.35, 1.95, -0.53), Vector3(0.08, 0.84, 0.08), wood_mat, false)
		_box(house, Vector3(side * 2.35, 1.95, 0.53), Vector3(0.08, 0.84, 0.08), wood_mat, false)
		_box(house, Vector3(side * 2.35, 1.55, 0), Vector3(0.08, 0.08, 1.08), wood_mat, false)
		_box(house, Vector3(side * 2.35, 2.35, 0), Vector3(0.08, 0.08, 1.08), wood_mat, false)
	var door := StaticBody3D.new()
	door.name = "FrontDoor"
	door.position = Vector3(-0.72, 0.0, -2.0)
	door.set_script(load("res://scripts/village_door.gd"))
	var door_mesh := MeshInstance3D.new()
	var door_box := BoxMesh.new()
	door_box.size = Vector3(1.42, 2.35, 0.12)
	door_mesh.mesh = door_box
	door_mesh.position = Vector3(0.71, 1.18, 0)
	door_mesh.material_override = wood_mat
	door.add_child(door_mesh)
	var door_collision := CollisionShape3D.new()
	var door_shape := BoxShape3D.new()
	door_shape.size = door_box.size
	door_collision.shape = door_shape
	door_collision.position = door_mesh.position
	door.add_child(door_collision)
	house.add_child(door)
	# Furniture and warm interior lighting give each house a usable interior footprint.
	_box(house, Vector3(-1.35, 0.42, 0.95), Vector3(1.45, 0.55, 1.9), wood_mat, true)
	_box(house, Vector3(-1.35, 0.73, 0.95), Vector3(1.35, 0.12, 1.75), wall_mat, false)
	_box(house, Vector3(1.1, 0.68, 0.65), Vector3(1.1, 0.12, 0.85), wood_mat, true)
	for leg_x in [-0.42, 0.42]:
		for leg_z in [-0.3, 0.3]:
			_box(house, Vector3(1.1 + leg_x, 0.34, 0.65 + leg_z), Vector3(0.09, 0.62, 0.09), wood_mat, true)
	_box(house, Vector3(1.75, 1.05, 1.35), Vector3(0.38, 1.8, 0.95), wood_mat, true)
	_box(house, Vector3(1.75, 1.98, 1.35), Vector3(0.42, 0.12, 1.0), roof_mat, false)
	_box(house, Vector3(-2.55, 2.3, 0.8), Vector3(0.35, 1.1, 0.45), stone, true)
	_box(house, Vector3(-2.55, 3.15, 0.8), Vector3(0.48, 0.16, 0.58), roof_mat, false)
	var interior_light := OmniLight3D.new()
	interior_light.position = Vector3(0, 2.55, 0)
	interior_light.light_color = Color(1.0, 0.72, 0.46)
	interior_light.light_energy = 0.28
	interior_light.omni_range = 5.0
	house.add_child(interior_light)
	# Two pitched roof planes form the existing gable roof.
	var left_roof := _box(house, Vector3(-1.35, 3.35, 0), Vector3(2.95, 0.22, 4.8), roof_mat, true)
	var right_roof := _box(house, Vector3(1.35, 3.35, 0), Vector3(2.95, 0.22, 4.8), roof_mat, true)
	left_roof.rotation.z = -0.42
	right_roof.rotation.z = 0.42

func _material(color: Color, metallic: float = 0.0, glow: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.94
	mat.metallic = metallic
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.4
	return mat

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid: bool) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	mesh.material_override = mat
	root.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	parent.add_child(root)
	return root

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.08
	mesh.height = height
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	parent.add_child(node)
	return node

func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.015
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	parent.add_child(node)
	return node
