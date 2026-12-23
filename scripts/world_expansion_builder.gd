extends Node3D

# Streams independent authored PackedScenes. Connecting trails remain resident.
var _loaded_regions: Dictionary = {}
var _stream_player: Node3D

const REGION_LOAD_DISTANCE := 220.0
const REGION_UNLOAD_DISTANCE := 285.0

var region_specs: Array[Dictionary] = [
	{"id": "pinewood_expanse", "center": Vector3(-18, 0, -158), "scene": "res://scenes/regions/pinewood_expanse.tscn"},
	{"id": "floodplain_valley", "center": Vector3(12, 0, -292), "scene": "res://scenes/regions/floodplain_valley.tscn"},
	{"id": "old_quarry", "center": Vector3(-132, 0, -430), "scene": "res://scenes/regions/old_quarry.tscn"},
	{"id": "overgrown_farmland", "center": Vector3(130, 0, -430), "scene": "res://scenes/regions/overgrown_farmland.tscn"},
	{"id": "riverside_ruins", "center": Vector3(0, 0, -555), "scene": "res://scenes/regions/riverside_ruins.tscn"},
	{"id": "storm_ridge", "center": Vector3(0, 0, -690), "scene": "res://scenes/regions/storm_ridge.tscn"}
]

func _ready() -> void:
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
			var region := _instantiate_region(spec)
			if is_instance_valid(region):
				_loaded_regions[region_id] = region

func _instantiate_region(spec: Dictionary) -> Node3D:
	var scene_path: String = spec["scene"]
	if not ResourceLoader.exists(scene_path):
		push_error("Missing authored region scene: " + scene_path)
		return null
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		push_error("Region resource is not a PackedScene: " + scene_path)
		return null
	var region := packed_scene.instantiate() as Node3D
	if region == null:
		push_error("Region scene root must inherit Node3D: " + scene_path)
		return null
	region.position = spec["center"]
	region.name = String(spec["id"])
	add_child(region)
	return region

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
