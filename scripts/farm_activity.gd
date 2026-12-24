extends Node3D
## Playable opening farm activity: chicken pen, roaming chickens and farmer chase.
## All meshes here are blockout placeholders; the final human/chicken rigs and authored farm set
## must replace them after their source assets are imported and licence-checked.

const FARM_CENTER := Vector3(29.0, 0.0, 6.0)
const PEN_HALF := Vector2(5.5, 4.0)

func _ready() -> void:
	add_to_group("farm_activity")
	_build_farm_set()
	_spawn_chickens()
	_spawn_farmer()

func _build_farm_set() -> void:
	var earth := _material(Color(0.30, 0.23, 0.15))
	var wood := _material(Color(0.22, 0.14, 0.085))
	var plaster := _material(Color(0.50, 0.40, 0.28))
	_box(FARM_CENTER + Vector3(0, 0.015, 0), Vector3(15.5, 0.03, 12.0), earth, false, "ChickenYard")
	# Fence leaves an opening on the west side so the mother can enter and escape.
	for z in [-4.0, 4.0]:
		_box(FARM_CENTER + Vector3(0, 0.65, z), Vector3(12.0, 1.3, 0.18), wood, true, "PenFence")
	for x in [6.0]:
		_box(FARM_CENTER + Vector3(x, 0.65, 0), Vector3(0.18, 1.3, 8.0), wood, true, "PenFence")
	for x in [-6.0]:
		_box(FARM_CENTER + Vector3(x, 0.65, -2.0), Vector3(0.18, 1.3, 4.0), wood, true, "PenFence")
		_box(FARM_CENTER + Vector3(x, 0.65, 3.0), Vector3(0.18, 1.3, 2.0), wood, true, "PenFence")
	# A small coop and barn wall establish the farm location without blocking the gameplay route.
	_box(FARM_CENTER + Vector3(8.0, 1.45, -1.0), Vector3(5.0, 2.9, 5.0), plaster, true, "FarmShed_Blockout")
	_box(FARM_CENTER + Vector3(8.0, 2.98, -1.0), Vector3(5.5, 0.18, 5.5), wood, true, "FarmShedRoof_Blockout")
	for i in range(5):
		_box(FARM_CENTER + Vector3(-5.0 + i * 2.5, 0.42, -5.8), Vector3(0.12, 0.84, 0.12), wood, true, "FencePost")

func _spawn_chickens() -> void:
	for i in range(6):
		var chicken := CharacterBody3D.new()
		chicken.name = "FarmChicken_%02d" % (i + 1)
		chicken.set_script(load("res://scripts/farm_chicken.gd"))
		chicken.set("pen_center", FARM_CENTER)
		chicken.set("pen_half_size", PEN_HALF)
		add_child(chicken)
		chicken.global_position = FARM_CENTER + Vector3(randf_range(-4.5, 4.5), 0.1, randf_range(-3.0, 3.0))

func _spawn_farmer() -> void:
	var farmer := CharacterBody3D.new()
	farmer.name = "FarmFarmer"
	farmer.set_script(load("res://scripts/farm_farmer.gd"))
	farmer.set("home", FARM_CENTER + Vector3(1.0, 0.0, 7.0))
	farmer.set("safe_meadow_x", 13.0)
	add_child(farmer)
	farmer.global_position = FARM_CENTER + Vector3(1.0, 0.1, 7.0)

func on_chicken_stolen(chicken: Node3D, actor: Node3D) -> void:
	var farmer := get_tree().get_first_node_in_group("farm_farmer")
	if farmer != null and farmer.has_method("alert"):
		farmer.alert(actor, chicken)

func _box(pos: Vector3, size: Vector3, material: Material, solid: bool, node_name: String) -> void:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	root.name = node_name
	root.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	root.add_child(mesh)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		root.add_child(collision)
	add_child(root)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	return material
