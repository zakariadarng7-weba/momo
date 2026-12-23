extends Node3D
## Reusable authored region scene. Each biome is a separate PackedScene with its own
## deterministic terrain mesh, collision, discovery volume and local prop set.

@export var region_id := "region"
@export var display_title := "Region"
@export_multiline var description := ""
@export_enum("forest", "floodplain", "quarry", "farmland", "ruins", "ridge") var biome := "forest"
@export var dimensions := Vector2(190.0, 145.0)
@export var terrain_amplitude := 5.0
@export var prop_count := 24
@export var ground_color := Color(0.16, 0.21, 0.15)

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = abs(hash(region_id))
	_build_terrain()
	_build_props()
	_add_discovery_volume()

func _build_terrain() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(_rng.seed)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.018 if biome != "ridge" else 0.027
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.48
	noise.fractal_lacunarity = 2.1

	var resolution := 64
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for z in range(resolution + 1):
		for x in range(resolution + 1):
			var u := float(x) / float(resolution)
			var v := float(z) / float(resolution)
			var local_x := (u - 0.5) * dimensions.x
			var local_z := (v - 0.5) * dimensions.y
			var broad := noise.get_noise_2d(local_x + global_position.x, local_z + global_position.z)
			var detail := noise.get_noise_2d((local_x + global_position.x) * 2.7, (local_z + global_position.z) * 2.7) * 0.22
			var height := (broad + detail) * terrain_amplitude
			if biome == "floodplain":
				height *= 0.42
			elif biome == "quarry":
				height -= absf(local_x) * 0.018
			elif biome == "farmland":
				height *= 0.34
			elif biome == "ridge":
				height += absf(broad) * terrain_amplitude * 0.55
			vertices.append(Vector3(local_x, height, local_z))
			uvs.append(Vector2(u * 8.0, v * 8.0))
			var tint := 0.90 + clampf(height / maxf(terrain_amplitude, 0.1), -1.0, 1.0) * 0.10
			colors.append(Color(tint, tint, tint, 1.0))
	for z in range(resolution):
		for x in range(resolution):
			var a := z * (resolution + 1) + x
			var b := a + 1
			var c := a + resolution + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in indices:
		surface.set_color(colors[index])
		surface.set_uv(uvs[index])
		surface.add_vertex(vertices[index])
	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var terrain := MeshInstance3D.new()
	terrain.name = "AuthoredTerrain"
	terrain.mesh = terrain_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = ground_color
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = material
	add_child(terrain)
	terrain.create_trimesh_collision()

func _build_props() -> void:
	for i in range(prop_count):
		var x := _rng.randf_range(-dimensions.x * 0.46, dimensions.x * 0.46)
		var z := _rng.randf_range(-dimensions.y * 0.46, dimensions.y * 0.46)
		if absf(x) < 7.0:
			continue
		var local_position := Vector3(x, _sample_height(x, z), z)
		if biome == "forest" or (biome == "ridge" and i % 3 == 0):
			_add_tree(local_position, _rng.randf_range(0.8, 1.65))
		elif biome == "farmland" and i % 3 == 0:
			_add_crop_row(local_position)
		else:
			_add_rock(local_position, _rng.randf_range(0.7, 3.6))
	if biome == "farmland":
		_add_farmstead(Vector3(42.0, _sample_height(42.0, -34.0), -34.0))
	elif biome == "quarry":
		_add_quarry_remnants()
	elif biome == "ruins":
		_add_ruin_clusters()

func _sample_height(x: float, z: float) -> float:
	var noise := FastNoiseLite.new()
	noise.seed = int(_rng.seed)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.018 if biome != "ridge" else 0.027
	var h := noise.get_noise_2d(x + global_position.x, z + global_position.z) * terrain_amplitude
	if biome == "floodplain":
		h *= 0.42
	elif biome == "farmland":
		h *= 0.34
	return h

func _add_tree(pos: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_value
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.36
	trunk_mesh.height = 5.6
	trunk.mesh = trunk_mesh
	trunk.position.y = 2.8
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.17, 0.12, 0.085)
	bark.roughness = 1.0
	trunk.material_override = bark
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.25
	crown_mesh.height = 5.1
	crown.mesh = crown_mesh
	crown.position.y = 5.4
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.075, _rng.randf_range(0.14, 0.23), 0.10)
	leaves.roughness = 1.0
	crown.material_override = leaves
	root.add_child(crown)
	var wind_receiver := Node3D.new()
	wind_receiver.name = "WindResponse"
	wind_receiver.set_script(load("res://scripts/wind_reactive_prop.gd"))
	root.add_child(wind_receiver)
	add_child(root)

func _add_rock(pos: Vector3, size: float) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.8
	rock.mesh = mesh
	rock.position = pos + Vector3.UP * size * 0.45
	rock.scale = Vector3(size, size * _rng.randf_range(0.45, 1.1), size * _rng.randf_range(0.7, 1.4))
	rock.rotation.y = _rng.randf_range(0.0, TAU)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.25, 0.22)
	material.roughness = 1.0
	rock.material_override = material
	add_child(rock)

func _add_crop_row(pos: Vector3) -> void:
	var row := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.28, 0.42, 8.0)
	row.mesh = mesh
	row.position = pos + Vector3.UP * 0.22
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.34, 0.28, 0.15)
	row.material_override = material
	add_child(row)

func _add_farmstead(pos: Vector3) -> void:
	var house := Node3D.new()
	house.name = "Farmhouse_Blockout"
	house.position = pos
	add_child(house)
	_add_box(house, Vector3(0, 1.8, 0), Vector3(9, 3.6, 7), Color(0.43, 0.37, 0.28), true)
	_add_box(house, Vector3(0, 4.0, 0), Vector3(10, 0.35, 8), Color(0.17, 0.14, 0.12), true)

func _add_quarry_remnants() -> void:
	for i in range(5):
		_add_box(self, Vector3(-22.0 + float(i) * 11.0, 2.5, -8.0), Vector3(0.7, 5.0, 0.7), Color(0.19, 0.17, 0.14), true)
	_add_box(self, Vector3(0, 5.0, -8), Vector3(55, 0.45, 1.2), Color(0.23, 0.20, 0.16), false)

func _add_ruin_clusters() -> void:
	for i in range(8):
		var x := -72.0 + float(i % 4) * 48.0
		var z := -34.0 + float(i / 4) * 62.0
		_add_box(self, Vector3(x, _sample_height(x, z) + 1.2, z), Vector3(6, 2.4, 0.45), Color(0.34, 0.31, 0.25), true)
		_add_box(self, Vector3(x - 2.8, _sample_height(x - 2.8, z) + 1.5, z + 1.8), Vector3(0.45, 3.0, 4.0), Color(0.34, 0.31, 0.25), true)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material_override = material
	root.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	parent.add_child(root)

func _add_discovery_volume() -> void:
	var area := Area3D.new()
	area.name = "RegionEntry_" + region_id
	area.position.y = 2.0
	area.collision_layer = 0
	area.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(dimensions.x * 0.82, 9.0, dimensions.y * 0.82)
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_region_entered)
	add_child(area)

func _on_region_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var visit_flag := "visited_" + region_id
	if bool(GameManager.story_flags.get(visit_flag, false)):
		return
	GameManager.story_flags[visit_flag] = true
	GameManager.set_message(display_title + " — " + description)
	GameManager.save_game()
