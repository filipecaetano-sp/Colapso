shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color = vec4(0.3,0.3,0.3,1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float texture_scale = 0.45;
uniform float strength = 0.25;
uniform float roughness_value = 0.95;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float surface_grain(vec2 p) {
	return mix(texture(grain,p*0.36).r,texture(grain,p*5.0).r,0.55);
}
void fragment() {
	vec3 p = world_position * texture_scale;
	vec3 weights = abs(normalize(world_normal));
	weights = weights * weights;
	weights /= max(weights.x+weights.y+weights.z,0.001);
	float wear = surface_grain(p.yz)*weights.x + surface_grain(p.xz)*weights.y + surface_grain(p.xy)*weights.z;
	ALBEDO = tint.rgb * (1.0 + (wear - 0.5) * strength);
	ROUGHNESS = roughness_value;
	SPECULAR = 0.18;
}
