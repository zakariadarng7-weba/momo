extends Node3D

# Expands the prologue into a connected multi-biome world blockout.
# These are navigable layout foundations, not final terrain or production art.

var rng := RandomNumberGenerator.new()
var _loaded_regions: Dictionary = {}
var _stream_player: Node3D

const REGION_LOAD_DISTANCE := 220.0
const REGION_UNLOAD_DISTANCE := 285.0

var region_specs: Array[Dictionary] = [
	{"id": "pinewood_expanse", "center": Vector3(-18, 0, -158)},
	{"id": "floodplain_valley", "center": Vector3(12, 0, -292)},
	{"id": "old_quarry", "center": Vector3(-132, 0, -430)},
	{"id": "overgrown_farmland", "center": Vector3(130, 0, -430)},
	{"id": "riverside_ruins", "center": Vector3(0, 0, -555)},
	{"id": "storm_ridge", "center": Vector3(0, 0, -690)}
]

func _ready() -> void:
	rng.seed = 240619
	_build_long_trails()

func _process(_delta: float) -> void:
	if not is_instance_valid(_stream_player):
		_stream_player = get_tree().get_first_node_in_group("player") as Node3D
	if is_instance_valid(_stream_player):
		_update_region_streaming()

func _update_region_streaming() -> void:
	var player_xz := Vector2(_stream_player.global_position.x, _stream_player.global_position.z)
	for spec in region_specs:
		var region_id: String = spec["id"]
		var center: Vector3 = spec["center"]
		var distance := player_xz.distance_to(Vector2(center.x, center.z))
		if _loaded_regions.has(region_id):
			if distance > REGION_UNLOAD_DISTANCE:
				var loaded_region := _loaded_regions[region_id] as Node3D
				if is_instance_valid(loaded_region):
					loaded_region.queue_free()
				_loaded_regions.erase(region_id)
		elif distance <= REGION_LOAD_DISTANCE:
			var region := _create_region(region_id)
			if is_instance_valid(region):
				_loaded_regions[region_id] = region

func _create_region(region_id: String) -> Node3D:
	match region_id:
		"pinewood_expanse":
			_build_region("Pinewood Expanse", "pinewood_expanse", Vector3(-18, 0, -158), Vector2(190, 145), Color(0.12, 0.19, 0.13), 22, "Dense pine forest with alternate trails and hidden clearings.")
			return get_node_or_null("pinewood_expanse") as Node3D
		"floodplain_valley":
			_build_region("Floodplain Valley", "floodplain_valley", Vector3(12, 0, -292), Vector2(220, 125), Color(0.16, 0.21, 0.15), 12, "A broad lowland shaped by the river, marshes and washed-out paths.")
			return get_node_or_null("floodplain_valley") as Node3D
		"old_quarry":
			_build_quarry_region()
			return get_node_or_null("OldQuarry") as Node3D
		"overgrown_farmland":
			_build_farmland_region()
			return get_node_or_null("OvergrownFarmland") as Node3D
		"riverside_ruins":
			_build_ruined_settlement()
			return get_node_or_null("AbandonedRiversideSettlement") as Node3D
		"storm_ridge":
			_build_storm_ridge()
			return get_node_or_null("StormRidge") as Node3D
	return null

func _build_region(title: String, region_id: String, center: Vector3, dimensions: Vector2, ground_color: Color, prop_count: int, description: String) -> void:
	var region := Node3D.new()
	region.name = region_id
	region.position = center
	add_child(region)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = dimensions
	ground.mesh = plane
	ground.material_override = _mat(ground_color)
	region.add_child(ground)
	for i in range(prop_count):
		var x := rng.randf_range(-dimensions.x * 0.46, dimensions.x * 0.46)
		var z := rng.randf_range(-dimensions.y * 0.46, dimensions.y * 0.46)
		if absf(x) < 8.0:
			continue
		if region_id == "pinewood_expanse":
			_add_tree(region, Vector3(x, 0, z), rng.randf_range(0.8, 1.7))
		else:
			_add_rock(region, Vector3(x, 0.1, z), rng.randf_range(0.8, 2.8))
	_add_region_trigger(region, title, region_id, description, dimensions)

func _build_quarry_region() -> void:
	var center := Vector3(-132, 0, -430)
	var region := Node3D.new()
	region.name = "OldQuarry"
	region.position = center
	add_child(region)
	_add_region_trigger(region, "Old Quarry", "old_quarry", "The old quarry cuts deep into the hillside. Look for a route through the broken machinery.", Vector2(150, 135))
	var floor_mesh := MeshInstance3D.new()
	var floor := PlaneMesh.new()
	floor.size = Vector2(150, 135)
	floor_mesh.mesh = floor
	floor_mesh.material_override = _mat(Color(0.25, 0.24, 0.21))
	region.add_child(floor_mesh)
	for i in range(16):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -58.0 + float(i) * 7.2
		_add_rock(region, Vector3(side * (48.0 + float(i % 3) * 7.0), 1.0, z), rng.randf_range(5.0, 10.0))
	for i in range(5):
		var support := _box(region, Vector3(-22.0 + float(i) * 11.0, 2.5, -8.0), Vector3(0.7, 5.0, 0.7), _mat(Color(0.19, 0.17, 0.14)), true)
		support.name = "AbandonedConveyorSupport_%02d" % i
	_add_box(region, Vector3(0, 5.0, -8), Vector3(55, 0.45, 1.2), _mat(Color(0.23, 0.20, 0.16)), false)

func _build_farmland_region() -> void:
	var center := Vector3(130, 0, -430)
	var region := Node3D.new()
	region.name = "OvergrownFarmland"
	region.position = center
	add_child(region)
	_add_region_trigger(region, "Overgrown Farmland", "overgrown_farmland", "Old crop rows lead toward an isolated farmhouse and a path back to the valley.", Vector2(170, 150))
	var floor_mesh := MeshInstance3D.new()
	var floor := PlaneMesh.new()
	floor.size = Vector2(170, 150)
	floor_mesh.mesh = floor
	floor_mesh.material_override = _mat(Color(0.25, 0.29, 0.16))
	region.add_child(floor_mesh)
	for row in range(12):
		var x := -68.0 + float(row) * 12.0
		for segment in range(5):
			var z := -52.0 + float(segment) * 22.0
			_add_box(region, Vector3(x, 0.22, z), Vector3(0.35, 0.44, 12.0), _mat(Color(0.31, 0.25, 0.13)), false)
	for side in [-1.0, 1.0]:
		_add_tree(region, Vector3(side * 68.0, 0, 52.0), 1.5)
	_build_farmhouse(region, Vector3(48, 0, -35))

func _build_farmhouse(parent: Node3D, origin: Vector3) -> void:
	var house := Node3D.new()
	house.name = "AbandonedFarmhouse_Blockout"
	house.position = origin
	parent.add_child(house)
	var wall := _mat(Color(0.43, 0.37, 0.28))
	var roof := _mat(Color(0.17, 0.14, 0.12))
	_add_box(house, Vector3(0, 1.8, 0), Vector3(9, 3.6, 7), wall, true)
	_add_box(house, Vector3(0, 4.0, 0), Vector3(10, 0.35, 8), roof, true)
	_add_box(house, Vector3(-4.7, 2.4, -1.5), Vector3(0.6, 1.4, 0.7), _mat(Color(0.2, 0.18, 0.14)), true)
	_add_box(house, Vector3(0, 1.0, -3.56), Vector3(1.2, 2.0, 0.12), roof, false)

func _build_ruined_settlement() -> void:
	var region := Node3D.new()
	region.name = "AbandonedRiversideSettlement"
	region.position = Vector3(0, 0, -555)
	add_child(region)
	_add_region_trigger(region, "Riverside Ruins", "riverside_ruins", "A settlement left behind after the flood. Explore its collapsed homes and the old footbridge.", Vector2(190, 115))
	var floor_mesh := MeshInstance3D.new()
	var floor := PlaneMesh.new()
	floor.size = Vector2(190, 115)
	floor_mesh.mesh = floor
	floor_mesh.material_override = _mat(Color(0.19, 0.20, 0.16))
	region.add_child(floor_mesh)
	for i in range(8):
		var x := -72.0 + float(i % 4) * 48.0
		var z := -34.0 + float(i / 4) * 62.0
		var ruin := Node3D.new()
		ruin.name = "CollapsedHome_%02d" % i
		ruin.position = Vector3(x, 0, z)
		region.add_child(ruin)
		var wall_mat := _mat(Color(0.34, 0.31, 0.25))
		_add_box(ruin, Vector3(0, 1.2, 0), Vector3(6, 2.4, 0.45), wall_mat, true)
		_add_box(ruin, Vector3(-2.8, 1.5, 1.8), Vector3(0.45, 3.0, 4.0), wall_mat, true)
		_add_box(ruin, Vector3(1.4, 2.8, -0.6), Vector3(3.4, 0.3, 2.6), _mat(Color(0.18, 0.15, 0.12)), true)
	for i in range(12):
		_add_rock(region, Vector3(rng.randf_range(-85, 85), 0.15, rng.randf_range(-48, 48)), rng.randf_range(0.7, 2.2))

func _build_storm_ridge() -> void:
	var region := Node3D.new()
	region.name = "StormRidge"
	region.position = Vector3(0, 0, -690)
	add_child(region)
	_add_region_trigger(region, "Storm Ridge", "storm_ridge", "The exposed ridge overlooks the valley. The storm is strongest here.", Vector2(250, 150))
	var floor_mesh := MeshInstance3D.new()
	var floor := PlaneMesh.new()
	floor.size = Vector2(250, 150)
	floor_mesh.mesh = floor
	floor_mesh.material_override = _mat(Color(0.20, 0.21, 0.19))
	region.add_child(floor_mesh)
	for i in range(26):
		var x := rng.randf_range(-112, 112)
		var z := rng.randf_range(-65, 65)
		_add_rock(region, Vector3(x, 0.4, z), rng.randf_range(2.0, 6.0))
	for side in [-1.0, 1.0]:
		_add_box(region, Vector3(side * 118, 8, 0), Vector3(8, 16, 150), _mat(Color(0.13, 0.14, 0.14)), true)

func _build_long_trails() -> void:
	var trail_mat := _mat(Color(0.24, 0.20, 0.14))
	var points := [
		Vector3(0, 0.035, -112), Vector3(-18, 0.035, -180),
		Vector3(12, 0.035, -292), Vector3(-36, 0.035, -360),
		Vector3(-132, 0.035, -430), Vector3(0, 0.035, -555),
		Vector3(0, 0.035, -690)
	]
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var midpoint := (a + b) * 0.5
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		var angle := atan2(b.x - a.x, b.z - a.z)
		var trail := _box(self, midpoint, Vector3(5.5, 0.07, length), trail_mat, false)
		trail.rotation.y = angle
		trail.name = "ConnectingTrail_%02d" % i

func _add_region_trigger(parent: Node3D, title: String, region_id: String, description: String, dimensions: Vector2) -> void:
	var area := Area3D.new()
	area.name = "RegionEntry_" + region_id
	area.position = Vector3(0, 1.0, 0)
	area.collision_layer = 0
	area.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(dimensions.x * 0.8, 5.0, dimensions.y * 0.8)
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_region_entered.bind(title, region_id, description))
	parent.add_child(area)

func _on_region_entered(body: Node3D, title: String, region_id: String, description: String) -> void:
	if not body.is_in_group("player"):
		return
	var visit_flag := "visited_" + region_id
	if bool(GameManager.story_flags.get(visit_flag, false)):
		return
	GameManager.story_flags[visit_flag] = true
	GameManager.set_message(title + " — " + description)
	GameManager.save_game()

func _add_tree(parent: Node3D, pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.38
	trunk_mesh.height = 5.2
	trunk.mesh = trunk_mesh
	trunk.material_override = _mat(Color(0.16, 0.11, 0.075))
	trunk.position.y = 2.6
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.2
	crown_mesh.height = 5.0
	crown.mesh = crown_mesh
	crown.material_override = _mat(Color(0.09, rng.randf_range(0.15, 0.22), 0.11))
	crown.position.y = 5.2
	root.add_child(crown)
	parent.add_child(root)

func _add_rock(parent: Node3D, pos: Vector3, size: float) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	rock.mesh = mesh
	rock.position = pos
	rock.scale = Vector3(size, size * rng.randf_range(0.45, 1.1), size * rng.randf_range(0.7, 1.4))
	rock.rotation.y = rng.randf_range(0.0, TAU)
	rock.material_override = _mat(Color(0.23, 0.24, 0.22))
	parent.add_child(rock)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, solid: bool) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material
	root.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape
		root.add_child(collision)
	parent.add_child(root)
	return root
