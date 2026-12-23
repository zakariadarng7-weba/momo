extends Node3D

@export var wind_speed := 0.7
@export var wind_force := 13.0
@export var wind_radius := 52.0
@export var vertical_lift := 0.24
@export_range(0.0, 0.8, 0.05) var gust_strength := 0.28
@export_range(0.1, 3.0, 0.05) var gust_frequency := 0.85
@export var lightning_interval := 8.0
@export var active := false
var elapsed := 0.0
var flash_time := 0.0
var flash_light: OmniLight3D
var funnel: Node3D
var _wind_audio: AudioStreamPlayer3D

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
	if active:
		_start_wind_audio()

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
		var gust_phase := elapsed * gust_frequency + distance * 0.035
		var gust_factor := 1.0 + sin(gust_phase) * gust_strength
		var force := (radial * 0.42 + tangent * 0.78 + Vector3.UP * vertical_lift) * wind_force * falloff * gust_factor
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
	flash_time = 0.0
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
	flash_time = 0.0
	if is_instance_valid(flash_light):
		flash_light.light_energy = 0.0
	if is_instance_valid(_wind_audio):
		_wind_audio.stop()

func _process(delta: float) -> void:
	if is_instance_valid(funnel):
		funnel.rotation.y += wind_speed * delta
	if not active:
		flash_light.light_energy = 0.0
		return
	elapsed += delta
	if flash_time > 0.0:
		flash_time -= delta
		flash_light.light_energy = 4.5 if flash_time > 0.08 else 0.0
	elif elapsed >= lightning_interval:
		elapsed = 0.0
		flash_time = 0.22
