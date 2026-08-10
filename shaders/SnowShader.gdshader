shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform vec4 IceColor : source_color = vec4(0.30, 0.72, 0.88, 1.0);
uniform vec4 FrostColor : source_color = vec4(0.88, 0.97, 1.0, 1.0);
uniform float WaveHeight : hint_range(0.0, 1.0) = 0.12;
uniform float WaveSpeed : hint_range(0.0, 2.0) = 0.35;
uniform float IceRoughness : hint_range(0.0, 1.0) = 0.72;

float ice_noise(vec2 p) {
	return sin(p.x * 0.17 + p.y * 0.11) * cos(p.y * 0.13 - p.x * 0.07);
}

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = ice_noise(world_position.xz + TIME * WaveSpeed) * WaveHeight;
	VERTEX.y += wave;
}

void fragment() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float cracks = smoothstep(0.82, 0.94, abs(sin(world_position.x * 0.08 + world_position.z * 0.12)));
	ALBEDO = mix(IceColor.rgb, FrostColor.rgb, cracks * 0.55);
	METALLIC = 0.12;
	ROUGHNESS = IceRoughness;
	SPECULAR = 0.65;
}
