extends StaticBody3D
## Reusable low fallen-branch traversal obstacle.
## The current mesh is a detailed procedural blockout; replace the visible
## geometry with the approved photogrammetry/Blender branch asset for final art.
## Keep collision and clearance tuned independently from the render mesh.

@export_range(2.0, 7.0, 0.1) var branch_length := 4.2
@export_range(0.08, 0.24, 0.01) var branch_radius := 0.16
@export_range(1.25, 1.65, 0.01) var underside_height := 1.32
@export var wood_color := Color(0.20, 0.12, 0.075)

var _bark_material: ShaderMaterial

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	_bark_material = _make_bark_material()
	_build_branch()

func _make_bark_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	var bark_shader := load("res://shaders/bark_procedural.gdshader") as Shader
	if bark_shader:
		material.shader = bark_shader
		material.set_shader_parameter("bark_mid", Color(wood_color.r, wood_color.g, wood_color.b, 1.0))
	return material

func _build_branch() -> void:
	var center_height := underside_height + branch_radius
	var visual := MeshInstance3D.new()
	visual.name = "FallenBranchVisual"
	var mesh := CylinderMesh.new()
	mesh.top_radius = branch_radius * 0.72
	mesh.bottom_radius = branch_radius * 1.08
	mesh.height = branch_length
	mesh.radial_segments = 18
	mesh.rings = 5
	visual.mesh = mesh
	visual.position = Vector3(0.0, center_height, 0.0)
	visual.rotation.z = PI * 0.5
	visual.material_override = _bark_material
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

	# Uneven broken limbs and knots break the clean primitive silhouette.
	_add_limb(Vector3(-0.88, center_height + 0.17, 0.02), Vector3(0.0, 0.0, -0.62), branch_radius * 0.46, 0.96)
	_add_limb(Vector3(0.74, center_height + 0.14, -0.03), Vector3(0.0, 0.0, 0.68), branch_radius * 0.40, 0.78)
	_add_limb(Vector3(-0.12, center_height - 0.11, 0.04), Vector3(0.0, 0.0, 0.34), branch_radius * 0.28, 0.48)
	_add_knot(Vector3(1.18, center_height + 0.025, branch_radius * 0.62), Vector3(0.12, 0.10, 0.07))
	_add_knot(Vector3(-1.36, center_height - 0.035, -branch_radius * 0.72), Vector3(0.09, 0.075, 0.06))

func _add_limb(origin: Vector3, tilt: Vector3, radius: float, length: float) -> void:
	var limb := MeshInstance3D.new()
	limb.name = "BrokenLimb"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.22
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	limb.mesh = mesh
	limb.position = origin
	limb.rotation = tilt
	limb.material_override = _bark_material
	add_child(limb)

func _add_knot(origin: Vector3, scale_value: Vector3) -> void:
	var knot := MeshInstance3D.new()
	knot.name = "BarkKnot"
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	knot.mesh = mesh
	knot.position = origin
	knot.scale = scale_value
	knot.material_override = _bark_material
	add_child(knot)
