extends MeshInstance3D

@export var drift_speed := 0.85
var elapsed := 0.0

func _ready() -> void:
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_alpha_prepass, cull_back;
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

func _process(delta: float) -> void:
	elapsed += delta
	for debris in get_tree().get_nodes_in_group("flood_debris"):
		var debris_node := debris as Node3D
		if debris_node == null or debris_node.get_parent() != self:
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
