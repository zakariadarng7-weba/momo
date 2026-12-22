extends Node3D

@export var wind_speed := 0.7
@export var lightning_interval := 8.0
var elapsed := 0.0
var flash_time := 0.0
var flash_light: OmniLight3D
var funnel: Node3D

func _ready() -> void:
	var imported_tornado := load("res://other model/tornado_2.glb") as PackedScene
	if imported_tornado:
		var model := imported_tornado.instantiate()
		model.name = "OriginalTornadoAsset"
		model.scale = Vector3.ONE * 0.8
		model.position.y = 1.0
		add_child(model)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(0.72, 0.82, 1.0)
	flash_light.light_energy = 0.0
	flash_light.omni_range = 42.0
	flash_light.position = Vector3(0, 20, 0)
	add_child(flash_light)
	funnel = Node3D.new()
	funnel.name = "TornadoAtmosphere"
	add_child(funnel)
	for i in range(9):
		var layer := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		var radius := lerpf(7.0, 1.0, float(i) / 8.0)
		cone.top_radius = radius * 0.82
		cone.bottom_radius = radius
		cone.height = 3.2
		layer.mesh = cone
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.19, 0.21, 0.22, 0.45)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		layer.material_override = material
		layer.position.y = 1.6 + i * 2.45
		layer.position.x = sin(i * 0.8) * 1.5
		funnel.add_child(layer)

func _process(delta: float) -> void:
	elapsed += delta
	funnel.rotation.y += wind_speed * delta
	if flash_time > 0.0:
		flash_time -= delta
		flash_light.light_energy = 4.5 if flash_time > 0.08 else 0.0
	elif elapsed >= lightning_interval:
		elapsed = 0.0
		flash_time = 0.22
