extends MeshInstance3D

@export var drift_speed := 0.85
@export var current_velocity := Vector3(2.15, 0.0, 0.12)
@export var flood_rise_speed := 0.22
@export var maximum_flood_rise := 2.2

var elapsed := 0.0
var _flood_active := false
var _flood_rise := 0.0
var _water_area: Area3D
var _water_collision: CollisionShape3D
var _flood_audio: AudioStreamPlayer3D
var _river_audio: AudioStreamPlayer3D
var _flood_debris_cache: Array[Node3D] = []
var _debris_cache_refresh_timer := 0.0
@export_range(0.1, 3.0, 0.1) var debris_cache_refresh_interval := 0.5

func _ready() -> void:
	add_to_group("water_current")
	_setup_water_shader()
	_setup_water_volume()
	_play_river_audio()
	_refresh_flood_debris_cache()

func _setup_water_shader() -> void:
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back;
uniform vec4 deep_color : source_color = vec4(0.025, 0.105, 0.13, 0.92);
uniform vec4 light_color : source_color = vec4(0.12, 0.30, 0.31, 0.88);
void vertex() {
	float broad = sin(VERTEX.x * 0.19 + TIME * 1.25) * 0.045;
	float cross_wave = cos(VERTEX.z * 0.72 - TIME * 1.8) * 0.022;
	VERTEX.y += broad + cross_wave;
}
void fragment() {
	float ripple = sin(UV.x * 92.0 + TIME * 2.0) * cos(UV.y * 24.0 - TIME * 1.5);
	float glint = smoothstep(0.72, 0.96, ripple);
	vec3 water_tone = mix(deep_color.rgb, light_color.rgb, 0.25 + glint * 0.42);
	ALBEDO = water_tone;
	METALLIC = 0.18;
	ROUGHNESS = 0.2;
	ALPHA = mix(deep_color.a, light_color.a, glint * 0.2);
}
"""
	var water_material := ShaderMaterial.new()
	water_material.shader = water_shader
	material_override = water_material

func _setup_water_volume() -> void:
	_water_area = Area3D.new()
	_water_area.name = "SwimmableWaterVolume"
	_water_area.collision_layer = 0
	_water_area.collision_mask = 1
	_water_area.monitoring = true
	_water_collision = CollisionShape3D.new()
	var volume_shape := BoxShape3D.new()
	volume_shape.size = Vector3(110.0, 2.8, 10.0)
	_water_collision.shape = volume_shape
	_water_collision.position.y = -0.45
	_water_area.add_child(_water_collision)
	_water_area.body_entered.connect(_on_water_body_entered)
	_water_area.body_exited.connect(_on_water_body_exited)
	add_child(_water_area)

func _on_water_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("set_water_state"):
		body.set_water_state(true, self)

func _on_water_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("clear_water_state"):
		body.clear_water_state(self)
	elif body.has_method("set_water_state"):
		body.set_water_state(false, self)

func get_current_at(_world_position: Vector3) -> Vector3:
	return current_velocity

func get_surface_height() -> float:
	return global_position.y

func start_flood() -> void:
	if _flood_active:
		return
	_flood_active = true
	_play_flood_audio()

func stop_flood() -> void:
	_flood_active = false
	if is_instance_valid(_flood_audio):
		_flood_audio.stop()

func _play_river_audio() -> void:
	var stream := load("res://music/allyinnature-running-stream-water-sound-239612.mp3") as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL: river ambience could not be loaded.")
		return
	stream.loop = true
	_river_audio = AudioStreamPlayer3D.new()
	_river_audio.name = "RiverAmbience3D"
	_river_audio.stream = stream
	_river_audio.volume_db = -13.0
	_river_audio.unit_size = 11.0
	_river_audio.max_distance = 95.0
	add_child(_river_audio)
	_river_audio.play()

func _play_flood_audio() -> void:
	var stream := load("res://music/freesound_community-water_flood_enhanced-31196.mp3") as AudioStreamMP3
	if stream == null:
		push_warning("THE LAST PETAL: flood ambience could not be loaded.")
		return
	stream.loop = true
	_flood_audio = AudioStreamPlayer3D.new()
	_flood_audio.name = "FloodSound3D"
	_flood_audio.stream = stream
	_flood_audio.volume_db = -9.0
	_flood_audio.unit_size = 12.0
	_flood_audio.max_distance = 85.0
	add_child(_flood_audio)
	_flood_audio.play()

func _refresh_flood_debris_cache() -> void:
	_flood_debris_cache.clear()
	for debris in get_tree().get_nodes_in_group("flood_debris"):
		var debris_node := debris as Node3D
		if debris_node != null and debris_node.get_parent() == self:
			_flood_debris_cache.append(debris_node)

func _process(delta: float) -> void:
	elapsed += delta
	_debris_cache_refresh_timer += delta
	if _debris_cache_refresh_timer >= debris_cache_refresh_interval:
		_debris_cache_refresh_timer = 0.0
		_refresh_flood_debris_cache()
	if _flood_active and _flood_rise < maximum_flood_rise:
		var rise := minf(flood_rise_speed * delta, maximum_flood_rise - _flood_rise)
		_flood_rise += rise
		position.y += rise
	for debris_node in _flood_debris_cache:
		if not is_instance_valid(debris_node) or debris_node.get_parent() != self:
			continue
		var drift_phase := float(debris_node.get_meta("drift_phase", 0.0))
		var drift_speed_for_log := drift_speed * (1.0 + drift_phase * 0.035)
		var local_position := debris_node.position
		local_position.x += drift_speed_for_log * delta
		if local_position.x > 55.0:
			local_position.x = -55.0
		local_position.y = 0.16 + sin(elapsed * 1.7 + drift_phase) * 0.045
		debris_node.position = local_position
		debris_node.rotation.y += delta * 0.12
