extends StaticBody3D
## Reusable low fallen-branch traversal obstacle.
## Its underside is tuned for the puppy's lowered sneak capsule; standing into
## the branch is physically blocked. Place only at story-approved route points.

@export_range(2.0, 7.0, 0.1) var branch_length := 4.2
@export_range(0.08, 0.24, 0.01) var branch_radius := 0.16
@export_range(1.25, 1.65, 0.01) var underside_height := 1.32
@export var wood_color := Color(0.20, 0.12, 0.075)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	_build_branch()

func _build_branch() -> void:
	var center_height := underside_height + branch_radius
	var visual := MeshInstance3D.new()
	visual.name = "FallenBranchVisual"
	var mesh := CylinderMesh.new()
	mesh.top_radius = branch_radius * 0.88
	mesh.bottom_radius = branch_radius
	mesh.height = branch_length
	visual.mesh = mesh
	visual.position = Vector3(0.0, center_height, 0.0)
	visual.rotation.z = PI * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = wood_color
	material.roughness = 0.94
	visual.material_override = material
	add_child(visual)

	var collision := CollisionShape3D.new()
	collision.name = "FallenBranchCollision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = branch_radius
	capsule.height = branch_length + branch_radius * 2.0
	collision.shape = capsule
	collision.position = Vector3(0.0, center_height, 0.0)
	collision.rotation.z = PI * 0.5
	add_child(collision)

	# Short broken stubs make the silhouette read as a fallen limb, not a pole.
	_add_stub(Vector3(-0.72, center_height + 0.19, 0.0), Vector3(0.0, 0.0, -0.55), branch_radius * 0.48, 0.95, material)
	_add_stub(Vector3(0.83, center_height + 0.16, 0.0), Vector3(0.0, 0.0, 0.62), branch_radius * 0.42, 0.82, material)

func _add_stub(origin: Vector3, tilt: Vector3, radius: float, length: float, material: Material) -> void:
	var stub := MeshInstance3D.new()
	stub.name = "BrokenTwig"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.35
	mesh.bottom_radius = radius
	mesh.height = length
	stub.mesh = mesh
	stub.position = origin
	stub.rotation = tilt
	stub.material_override = material
	add_child(stub)
