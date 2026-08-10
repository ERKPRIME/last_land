shader_type spatial;

uniform vec4 snow_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float whiteness : hint_range(0.0, 1.0) = 1.0;
uniform float u_metallic : hint_range(0.0, 1.0) = 0.05;
uniform float u_specular : hint_range(0.0, 1.0) = 0.25;
uniform float u_roughness : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec3 col = mix(vec3(0.75, 0.78, 0.82), snow_color.rgb, whiteness);
	ALBEDO = col;
	METALLIC = u_metallic;
	SPECULAR = u_specular;
	ROUGHNESS = u_roughness;
	ALPHA = snow_color.a;
}