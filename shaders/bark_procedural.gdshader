shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 bark_dark : source_color = vec4(0.075, 0.043, 0.024, 1.0);
uniform vec4 bark_mid : source_color = vec4(0.19, 0.105, 0.052, 1.0);
uniform vec4 bark_light : source_color = vec4(0.31, 0.19, 0.105, 1.0);
uniform float grain_scale : hint_range(8.0, 90.0) = 42.0;
uniform float crack_strength : hint_range(0.0, 1.0) = 0.62;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float broad = noise2d(uv * vec2(13.0, 5.0));
	float fine = noise2d(uv * vec2(grain_scale, 12.0));
	float fibers = sin(uv.x * 175.0 + broad * 8.0 + fine * 3.0) * 0.5 + 0.5;
	float cracks = smoothstep(0.68, 0.86, noise2d(uv * vec2(18.0, 3.2) + vec2(fine, broad)));
	float tone = clamp(0.22 + broad * 0.42 + fine * 0.20 + fibers * 0.16, 0.0, 1.0);
	vec3 bark = mix(bark_dark.rgb, bark_mid.rgb, smoothstep(0.12, 0.72, tone));
	bark = mix(bark, bark_light.rgb, smoothstep(0.70, 0.96, tone) * 0.36);
	bark = mix(bark, bark_dark.rgb * 0.72, cracks * crack_strength * 0.46);
	ALBEDO = bark;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
