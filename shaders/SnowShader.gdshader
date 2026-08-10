shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;

uniform vec4 out_color : source_color = vec4(0.42, 0.72, 0.84, 1.0);
uniform float amount : hint_range(0.05, 1.0) = 0.18;
uniform float beer_factor : hint_range(0.0, 10.0, 0.1) = 0.35;
uniform float alpha : hint_range(0.0, 1.0) = 0.58;
uniform float u_metallic : hint_range(0.0, 1.0) = 0.15;
uniform float u_specular : hint_range(0.0, 1.0) = 0.55;
uniform float u_roughness : hint_range(0.0, 1.0) = 0.48;
uniform sampler2D depth_texture : hint_depth_texture;

float wave_offset(float x, float z, float time) {
	return amount * 0.35 * (sin(x * 0.12 + time) + cos(z * 0.09 + time * 0.7));
}

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_pos.y += wave_offset(world_pos.x, world_pos.z, TIME * 0.45);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world_pos, 1.0)).xyz;
}

void fragment() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float frost = smoothstep(0.72, 0.97, abs(sin(world_pos.x * 0.07 + world_pos.z * 0.11)));
	ALBEDO = mix(out_color.rgb, vec3(0.88, 0.96, 1.0), frost * 0.35);
	METALLIC = u_metallic;
	SPECULAR = u_specular;
	ROUGHNESS = u_roughness;

	float d = texture(depth_texture, SCREEN_UV).r;
	d = d * 2.0 - 1.0;
	d = PROJECTION_MATRIX[3][2] / (d + PROJECTION_MATRIX[2][2]);
	float depth_alpha = 1.0 - exp(-max(d, 0.0) * beer_factor);
	ALPHA = clamp(alpha + depth_alpha * 0.35, 0.0, 0.82);
}
