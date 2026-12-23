extends Node3D

@export var wind_speed := 0.7
@export var wind_force := 13.0
@export var wind_radius := 52.0
@export var vertical_lift := 0.24
@export_range(0.0, 0.8, 0.05) var gust_strength := 0.28
@export_range(0.1, 3.0, 0.05) var gust_frequency := 0.85
@export var lightning_interval := 8.0
@export_range(2.0, 18.0, 0.5) var ramp_up_duration := 8.0
@export_range(0.0, 1.0, 0.05) var debris_spawn_strength := 0.7
@export var active := false
var elapsed := 0.0
var storm_elapsed := 0.0
var flash_time := 0.0
var flash_light: OmniLight3D
var funnel: Node3D
var _wind_audio: AudioStreamPlayer3D
var _rain_particles: CPUParticles3D
var _debris_particles: CPUParticles3D
var _storm_debris: Array[RigidBody3D] = []
var _debris_seed := 0
var _debris_activated := false

func _ready() -> void:
	add_to_group("tornado_controller")
	var imported_tornado := load("res://other model/tornado_2.glb") as PackedScene
	if imported_tornado:
		var model := imported_tornado.instantiate()
		model.name = "OriginalTornadoAsset"
		model.scale = Vector3.ONE * 0.8
		model.position.y = 1.0
		add_child(model)
		var animation_players := model.find_children("*", "AnimationPlayer", true, false)
		if not animation_players.is_empty():
			var model_player := animation_players[0] as AnimationPlayer
			for clip_name in model_player.get_animation_list():
				if clip_name == "RESET":
					continue
				var clip := model_player.get_animation(clip_name)
				clip.loop_mode = Animation.LOOP_LINEAR
				model_player.play(clip_name)
				break
		else:
			push_warning("Tornado GLB imported without an AnimationPlayer; its animated rig cannot play.")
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
	_setup_storm_particles()
	_setup_physical_debris()
	_set_storm_particles_active(active)
	if active:
		_activate_physical_debris()
		_start_wind_audio()

func _setup_storm_particles() -> void:
	# Reusable environmental VFX only; this does not assign a story location or sequence.
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "StormRain"
	_rain_particles.amount = 220
	_rain_particles.lifetime = 1.35
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(34.0, 13.0, 34.0)
	_rain_particles.position = Vector3(0.0, 13.0, 0.0)
	_rain_particles.direction = Vector3(0.12, -1.0, 0.0)
	_rain_particles.spread = 7.0
	_rain_particles.gravity = Vector3(0.0, -19.0, 0.0)
	_rain_particles.initial_velocity_min = 22.0
	_rain_particles.initial_velocity_max = 31.0
	_rain_particles.scale_amount_min = 0.75
	_rain_particles.scale_amount_max = 1.25
	var rain_mesh := QuadMesh.new()
	rain_mesh.size = Vector2(0.025, 0.72)
	var rain_material := StandardMaterial3D.new()
	rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_material.albedo_color = Color(0.58, 0.68, 0.76, 0.48)
	rain_material.no_depth_test = true
	rain_mesh.material = rain_material
	_rain_particles.mesh = rain_mesh
	add_child(_rain_particles)

	_debris_particles = CPUParticles3D.new()
	_debris_particles.name = "StormDebris"
	_debris_particles.amount = 72
	_debris_particles.lifetime = 3.2
	_debris_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_debris_particles.emission_box_extents = Vector3(22.0, 8.0, 22.0)
	_debris_particles.position = Vector3(0.0, 3.0, 0.0)
	_debris_particles.direction = Vector3(1.0, 0.12, 0.0)
	_debris_particles.spread = 165.0
	_debris_particles.gravity = Vector3(0.0, -2.8, 0.0)
	_debris_particles.initial_velocity_min = 4.0
	_debris_particles.initial_velocity_max = 12.0
	_debris_particles.angular_velocity_min = -240.0
	_debris_particles.angular_velocity_max = 240.0
	_debris_particles.scale_amount_min = 0.12
	_debris_particles.scale_amount_max = 0.42
	var debris_mesh := BoxMesh.new()
	debris_mesh.size = Vector3(0.42, 0.16, 0.09)
	var debris_material := StandardMaterial3D.new()
	debris_material.albedo_color = Color(0.24, 0.20, 0.14)
	debris_material.roughness = 1.0
	debris_mesh.material = debris_material
	_debris_particles.mesh = debris_mesh
	add_child(_debris_particles)


func _setup_physical_debris() -> void:
	# Small reusable collision-enabled fragments. Large vehicles and full tree trunks
	# must use authored scene props rather than pretending these fragments are cars.
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(hash(str(get_path()) + "_storm_debris"))
	for i in range(12):
		var body := RigidBody3D.new()
		body.name = "StormDebris_%02d" % i
		body.mass = rng.randf_range(1.2, 7.0)
		body.gravity_scale = 1.0
		body.contact_monitor = true
		body.max_contacts_reported = 4
		body.body_entered.connect(_on_debris_body_entered.bind(body))
		body.linear_damp = 0.12
		body.angular_damp = 0.18
		body.freeze = true
		body.add_to_group("wind_reactive")
		var mesh_instance := MeshInstance3D.new()
		var collision := CollisionShape3D.new()
		var size := Vector3(rng.randf_range(0.35, 1.25), rng.randf_range(0.12, 0.55), rng.randf_range(0.25, 1.1))
		if i % 4 == 0:
			var plank_mesh := BoxMesh.new()
			plank_mesh.size = size
			mesh_instance.mesh = plank_mesh
		elif i % 4 == 1:
			var metal_mesh := BoxMesh.new()
			metal_mesh.size = size * Vector3(0.72, 1.0, 0.72)
			mesh_instance.mesh = metal_mesh
		elif i % 4 == 2:
			var rock_mesh := SphereMesh.new()
			rock_mesh.radius = maxf(size.x, size.z) * 0.5
			rock_mesh.height = size.y * 1.8
			mesh_instance.mesh = rock_mesh
		else:
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = size.x * 0.42
			log_mesh.bottom_radius = size.x * 0.50
			log_mesh.height = size.z
			mesh_instance.mesh = log_mesh
			mesh_instance.rotation.x = PI * 0.5
		var material := StandardMaterial3D.new()
		material.roughness = 0.94
		material.albedo_color = Color(0.22, 0.16, 0.10) if i % 4 == 0 else (Color(0.28, 0.27, 0.24) if i % 4 == 1 else (Color(0.20, 0.22, 0.23) if i % 4 == 2 else Color(0.16, 0.105, 0.07)))
		mesh_instance.material_override = material
		body.add_child(mesh_instance)
		if i % 4 == 2:
			var sphere_shape := SphereShape3D.new()
			sphere_shape.radius = maxf(size.x, size.z) * 0.48
			collision.shape = sphere_shape
		elif i % 4 == 3:
			var log_shape := CylinderShape3D.new()
			log_shape.radius = size.x * 0.48
			log_shape.height = size.z
			collision.shape = log_shape
			collision.rotation.x = PI * 0.5
		else:
			var box_shape := BoxShape3D.new()
			box_shape.size = size
			collision.shape = box_shape
		body.add_child(collision)
		body.position = Vector3(rng.randf_range(-28.0, 28.0), rng.randf_range(1.2, 9.0), rng.randf_range(-28.0, 28.0))
		body.rotation = Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), rng.randf_range(-PI, PI))
		add_child(body)
		_storm_debris.append(body)

	# Larger collision-enabled objects give the tornado readable scale and weight.
	# These are explicitly named blockout physics actors until authored vehicle/tree
	# debris assets are inspected and assigned.
	_add_vehicle_shell(rng, Vector3(17.0, 0.75, -11.0))
	for i in range(2):
		_add_tree_trunk_debris(rng, i)
	for i in range(3):
		_add_branch_debris(rng, i)
	for i in range(2):
		_add_sheet_debris(rng, i)

func _register_large_debris(body: RigidBody3D, local_position: Vector3, rng: RandomNumberGenerator, impulse_scale: float) -> void:
	body.contact_monitor = true
	body.max_contacts_reported = 4
	body.body_entered.connect(_on_debris_body_entered.bind(body))
	body.linear_damp = 0.08
	body.angular_damp = 0.12
	body.freeze = true
	body.add_to_group("wind_reactive")
	body.position = local_position
	body.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-PI, PI), rng.randf_range(-0.35, 0.35))
	body.set_meta("storm_impulse_scale", impulse_scale)
	add_child(body)
	_storm_debris.append(body)

func _add_vehicle_shell(rng: RandomNumberGenerator, local_position: Vector3) -> void:
	var vehicle := RigidBody3D.new()
	vehicle.name = "VehicleShell_BlockoutFallback"
	vehicle.mass = 680.0
	vehicle.gravity_scale = 1.0
	var paint := _storm_material(Color(0.19, 0.25, 0.27))
	var glass := _storm_material(Color(0.055, 0.09, 0.11))
	var rubber := _storm_material(Color(0.025, 0.028, 0.03))
	_add_vehicle_box(vehicle, "Chassis", Vector3(0.0, 0.78, 0.0), Vector3(2.0, 0.62, 4.2), paint)
	_add_vehicle_box(vehicle, "Cabin", Vector3(0.0, 1.35, -0.48), Vector3(1.82, 0.92, 1.92), paint)
	_add_vehicle_box(vehicle, "Windshield_Blockout", Vector3(0.0, 1.42, -1.47), Vector3(1.62, 0.58, 0.06), glass, false)
	_add_vehicle_box(vehicle, "Roof", Vector3(0.0, 1.86, -0.48), Vector3(1.86, 0.12, 1.96), paint)
	for side in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			wheel.name = "WheelVisual"
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.39
			wheel_mesh.bottom_radius = 0.39
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(side * 1.02, 0.43, z)
			wheel.material_override = rubber
			vehicle.add_child(wheel)
			var wheel_collision := CollisionShape3D.new()
			var wheel_shape := SphereShape3D.new()
			wheel_shape.radius = 0.38
			wheel_collision.shape = wheel_shape
			wheel_collision.position = wheel.position
			vehicle.add_child(wheel_collision)
	_register_large_debris(vehicle, local_position, rng, 0.16)

func _add_vehicle_box(parent: RigidBody3D, node_name: String, local_position: Vector3, dimensions: Vector3, material: Material, solid: bool = true) -> void:
	var visual := MeshInstance3D.new()
	visual.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = material
	visual.position = local_position
	parent.add_child(visual)
	if solid:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		collision.position = local_position
		parent.add_child(collision)

func _add_tree_trunk_debris(rng: RandomNumberGenerator, index: int) -> void:
	var trunk := RigidBody3D.new()
	trunk.name = "FallenTreeTrunk_Blockout_%02d" % index
	trunk.mass = 42.0
	var visual := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.34
	mesh.bottom_radius = 0.48
	mesh.height = 7.2
	visual.mesh = mesh
	visual.rotation.x = PI * 0.5
	visual.material_override = _storm_material(Color(0.20, 0.13, 0.075))
	trunk.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.43
	shape.height = 7.0
	collision.shape = shape
	collision.rotation.x = PI * 0.5
	trunk.add_child(collision)
	var position := Vector3(rng.randf_range(-24.0, 24.0), rng.randf_range(1.5, 4.5), rng.randf_range(-24.0, 24.0))
	_register_large_debris(trunk, position, rng, 0.42)

func _add_branch_debris(rng: RandomNumberGenerator, index: int) -> void:
	var branch := RigidBody3D.new()
	branch.name = "FlyingBranch_Blockout_%02d" % index
	branch.mass = rng.randf_range(5.0, 12.0)
	var dimensions := Vector3(rng.randf_range(0.16, 0.28), rng.randf_range(0.18, 0.32), rng.randf_range(2.2, 3.8))
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = _storm_material(Color(0.25, 0.16, 0.09))
	branch.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	branch.add_child(collision)
	var position := Vector3(rng.randf_range(-26.0, 26.0), rng.randf_range(2.0, 8.0), rng.randf_range(-26.0, 26.0))
	_register_large_debris(branch, position, rng, 0.72)

func _add_sheet_debris(rng: RandomNumberGenerator, index: int) -> void:
	var sheet := RigidBody3D.new()
	sheet.name = "RoofSheet_Blockout_%02d" % index
	sheet.mass = 18.0
	var dimensions := Vector3(2.8, 0.10, 1.9)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	visual.mesh = mesh
	visual.material_override = _storm_material(Color(0.28, 0.30, 0.31))
	sheet.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	sheet.add_child(collision)
	var position := Vector3(rng.randf_range(-25.0, 25.0), rng.randf_range(2.5, 7.5), rng.randf_range(-25.0, 25.0))
	_register_large_debris(sheet, position, rng, 0.58)

func _storm_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material

func _storm_ramp_factor() -> float:
	if not active:
		return 0.0
	return clampf(storm_elapsed / maxf(ramp_up_duration, 0.1), 0.0, 1.0)

func _activate_physical_debris() -> void:
	if _debris_activated:
		return
	_debris_activated = true
	for i in range(_storm_debris.size()):
		var body := _storm_debris[i]
		if not is_instance_valid(body):
			continue
		body.freeze = false
		var offset := body.global_position - global_position
		var radial := Vector3(offset.x, 0.0, offset.z).normalized()
		if radial.length_squared() < 0.01:
			radial = Vector3.RIGHT
		var tangent := Vector3(-radial.z, 0.0, radial.x)
		var impulse_scale := float(body.get_meta("storm_impulse_scale", 1.0))
		var impulse := ( -radial * 1.8 + tangent * 2.6 + Vector3.UP * rng_debris_lift(i)) * body.mass * debris_spawn_strength * impulse_scale
		body.apply_central_impulse(impulse)
		body.apply_torque_impulse(Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, float(i)) * body.mass * 0.45)

func rng_debris_lift(index: int) -> float:
	return 1.2 + float(index % 4) * 0.38

func _set_storm_particles_active(enabled: bool) -> void:
	if is_instance_valid(_rain_particles):
		_rain_particles.emitting = enabled
		_rain_particles.speed_scale = 0.2 if enabled else 0.0
	if is_instance_valid(_debris_particles):
		_debris_particles.emitting = enabled
		_debris_particles.speed_scale = 0.2 if enabled else 0.0

func _physics_process(delta: float) -> void:
	if active:
		_apply_tornado_forces(delta)

func _apply_tornado_forces(delta: float) -> void:
	for reactive in get_tree().get_nodes_in_group("wind_reactive"):
		if not is_instance_valid(reactive) or reactive == self:
			continue
		var offset := reactive.global_position - global_position
		var horizontal := Vector3(offset.x, 0.0, offset.z)
		var distance := horizontal.length()
		if distance >= wind_radius or distance < 0.05:
			continue
		var falloff := 1.0 - distance / wind_radius
		var radial := -horizontal.normalized()
		var tangent := Vector3(-radial.z, 0.0, radial.x)
		var gust_phase := storm_elapsed * gust_frequency + distance * 0.035
		var gust_factor := 1.0 + sin(gust_phase) * gust_strength
		var ramp := _storm_ramp_factor()
		var force := (radial * 0.42 + tangent * 0.78 + Vector3.UP * vertical_lift) * wind_force * falloff * gust_factor * ramp
		if reactive is RigidBody3D:
			reactive.apply_central_force(force * reactive.mass)
		elif reactive.has_method("apply_wind_force"):
			reactive.apply_wind_force(force, delta)
		elif reactive.has_method("apply_wind"):
			reactive.apply_wind(force)

func start_storm() -> void:
	if active:
		return
	active = true
	elapsed = 0.0
	storm_elapsed = 0.0
	flash_time = 0.0
	_activate_physical_debris()
	_set_storm_particles_active(true)
	_start_wind_audio()

func _start_wind_audio() -> void:
	if is_instance_valid(_wind_audio):
		if not _wind_audio.playing:
			_wind_audio.play()
		return
	var stream := load("res://music/freesound_community-tornado-sound-better-quality-68141.mp3") as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL: tornado wind audio could not be loaded.")
		return
	stream.loop = true
	_wind_audio = AudioStreamPlayer3D.new()
	_wind_audio.name = "TornadoWind3D"
	_wind_audio.stream = stream
	_wind_audio.volume_db = -8.0
	_wind_audio.unit_size = 18.0
	_wind_audio.max_distance = 150.0
	add_child(_wind_audio)
	_wind_audio.play()

func stop_storm() -> void:
	active = false
	elapsed = 0.0
	storm_elapsed = 0.0
	flash_time = 0.0
	_set_storm_particles_active(false)
	if is_instance_valid(flash_light):
		flash_light.light_energy = 0.0
	if is_instance_valid(_wind_audio):
		_wind_audio.stop()


func _on_debris_body_entered(_other: Node, debris: RigidBody3D) -> void:
	if not is_instance_valid(debris) or bool(debris.get_meta("impact_dust_spawned", false)):
		return
	if debris.linear_velocity.length() < 7.0:
		return
	debris.set_meta("impact_dust_spawned", true)
	var dust := CPUParticles3D.new()
	dust.name = "StormImpactDust"
	dust.one_shot = true
	dust.amount = 22
	dust.lifetime = 0.7
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.45, 0.25, 0.45)
	dust.direction = Vector3.UP
	dust.spread = 115.0
	dust.gravity = Vector3(0.0, -4.5, 0.0)
	dust.initial_velocity_min = 1.2
	dust.initial_velocity_max = 4.8
	dust.scale_amount_min = 0.08
	dust.scale_amount_max = 0.22
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.08
	dust_mesh.height = 0.16
	var dust_material := StandardMaterial3D.new()
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material.albedo_color = Color(0.34, 0.29, 0.22, 0.58)
	dust_mesh.material = dust_material
	dust.mesh = dust_mesh
	add_child(dust)
	dust.global_position = debris.global_position
	dust.finished.connect(dust.queue_free)
	dust.emitting = true

func _process(delta: float) -> void:
	if is_instance_valid(funnel):
		var funnel_multiplier := lerpf(0.05, 1.6, _storm_ramp_factor()) if active else 0.05
		funnel.rotation.y += wind_speed * funnel_multiplier * delta
	if active:
		var ramp := _storm_ramp_factor()
		if is_instance_valid(_rain_particles):
			_rain_particles.speed_scale = lerpf(0.2, 1.0, ramp)
		if is_instance_valid(_debris_particles):
			var debris_angle := storm_elapsed * wind_speed * 1.8
			_debris_particles.direction = Vector3(cos(debris_angle), 0.16, sin(debris_angle))
			_debris_particles.speed_scale = lerpf(0.2, 1.25, ramp)
		if is_instance_valid(_wind_audio):
			_wind_audio.volume_db = lerpf(-24.0, -8.0, ramp)
	if not active:
		flash_light.light_energy = 0.0
		return
	elapsed += delta
	storm_elapsed += delta
	if flash_time > 0.0:
		flash_time -= delta
		flash_light.light_energy = 4.5 if flash_time > 0.08 else 0.0
	elif elapsed >= lightning_interval:
		elapsed = 0.0
		flash_time = 0.22
