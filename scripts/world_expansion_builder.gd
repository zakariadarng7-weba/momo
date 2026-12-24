extends Node3D

# Streams separate authored regions while the long, winding exploration paths remain resident.
var _loaded_regions: Dictionary = {}
var _stream_player: Node3D

const REGION_LOAD_DISTANCE := 220.0
const REGION_UNLOAD_DISTANCE := 285.0

# Main journey order: flood -> broad recovery traverse -> cave -> broad exit traverse -> tornado.
# The quarry, farmland and riverside ruins are optional side explorations, not story beats.
var region_specs: Array[Dictionary] = [
	{"id": "pinewood_expanse", "center": Vector3(-18, 0, -158), "scene": "res://scenes/regions/pinewood_expanse.tscn"},
	{"id": "floodplain_valley", "center": Vector3(12, 0, -292), "scene": "res://scenes/regions/floodplain_valley.tscn"},
	{"id": "post_flood_recovery", "center": Vector3(40, 0, -470), "scene": "res://scenes/regions/post_flood_recovery.tscn"},
	{"id": "old_quarry", "center": Vector3(-230, 0, -520), "scene": "res://scenes/regions/old_quarry.tscn"},
	{"id": "cave_passage", "center": Vector3(0, 0, -720), "scene": "res://scenes/regions/cave_passage.tscn"},
	{"id": "cave_exit_wilderness", "center": Vector3(-35, 0, -965), "scene": "res://scenes/regions/cave_exit_wilderness.tscn"},
	{"id": "overgrown_farmland", "center": Vector3(245, 0, -900), "scene": "res://scenes/regions/overgrown_farmland.tscn"},
	{"id": "riverside_ruins", "center": Vector3(260, 0, -1060), "scene": "res://scenes/regions/riverside_ruins.tscn"},
	{"id": "storm_ridge", "center": Vector3(0, 0, -1240), "scene": "res://scenes/regions/storm_ridge.tscn"}
]

func _ready() -> void:
	_build_long_trails()

func _process(_delta: float) -> void:
	# The controlled character changes from the mother to a puppy during the
	# story. A cached Node can remain valid after leaving the "player" group,
	# so validity alone is not enough to keep world streaming attached to the
	# currently controlled character.
	if not is_instance_valid(_stream_player) or not _stream_player.is_in_group("player"):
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
	var trail_mat := _mat(Color(0.22, 0.19, 0.14))
	# The trail bends through broad terrain rather than drawing one straight corridor.
	var before_cave := [
		Vector3(0, 0.035, -112),
		Vector3(-18, 0.035, -180),
		Vector3(12, 0.035, -292),
		Vector3(62, 0.035, -365),
		Vector3(40, 0.035, -470),
		Vector3(-12, 0.035, -555),
		Vector3(0, 0.035, -665)
	]
	var after_cave := [
		Vector3(0, 0.035, -775),
		Vector3(-58, 0.035, -855),
		Vector3(-35, 0.035, -965),
		Vector3(22, 0.035, -1080),
		Vector3(0, 0.035, -1240)
	]
	_build_path(before_cave, trail_mat, "MainTrail_BeforeCave", 5.5)
	_build_path(after_cave, trail_mat, "MainTrail_AfterCave", 5.5)
	# Optional side paths widen exploration without assigning extra story events.
	_build_path([
		Vector3(-12, 0.035, -555),
		Vector3(-115, 0.035, -530),
		Vector3(-230, 0.035, -520)
	], trail_mat, "OptionalQuarryTrail", 4.2)
	_build_path([
		Vector3(-35, 0.035, -965),
		Vector3(105, 0.035, -930),
		Vector3(245, 0.035, -900)
	], trail_mat, "OptionalFarmlandTrail", 4.2)
	_build_path([
		Vector3(22, 0.035, -1080),
		Vector3(145, 0.035, -1070),
		Vector3(260, 0.035, -1060)
	], trail_mat, "OptionalRuinsTrail", 4.2)

func _build_path(points: Array, material: Material, prefix: String, width: float) -> void:
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var midpoint := (a + b) * 0.5
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		var angle := atan2(b.x - a.x, b.z - a.z)
		var trail := _box(self, midpoint, Vector3(width, 0.07, length), material, false)
		trail.rotation.y = angle
		trail.name = "%s_%02d" % [prefix, i]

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
