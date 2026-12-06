shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color = vec4(0.3,0.3,0.3,1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float texture_scale = 0.45;
uniform float strength = 0.25;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv = world_position.xz * texture_scale;
	float fine = texture(grain, uv * 5.0).r;
	float coarse = texture(grain, uv * 0.36).r;
	float wear = mix(coarse, fine, 0.55);
	ALBEDO = tint.rgb * (1.0 + (wear - 0.5) * strength);
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
