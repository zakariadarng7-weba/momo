extends Node3D
## Parked truck prop blockout. This is not a drivable vehicle or a story-sequence placement.

func _ready() -> void:
	_build()

func _build() -> void:
	var paint := _mat(Color(0.20, 0.27, 0.29))
	var glass := _mat(Color(0.10, 0.16, 0.18))
	var rubber := _mat(Color(0.035, 0.04, 0.04))
	_box(Vector3(0, 1.0, 0.1), Vector3(2.3, 1.5, 4.6), paint, true, "CargoBody")
	_box(Vector3(0, 1.12, -2.0), Vector3(2.2, 1.65, 1.65), paint, true, "Cab")
	_box(Vector3(0, 1.42, -2.84), Vector3(1.75, 0.72, 0.08), glass, false, "Windshield")
	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.43
			cylinder.bottom_radius = 0.43
			cylinder.height = 0.24
			wheel.mesh = cylinder
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * 1.18, 0.43, z)
			wheel.material_override = rubber
			add_child(wheel)
			var body := StaticBody3D.new()
			body.position = wheel.position
			var shape := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 0.43
			shape.shape = sphere
			body.add_child(shape)
			add_child(body)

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
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		root.add_child(shape)
	add_child(root)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material
