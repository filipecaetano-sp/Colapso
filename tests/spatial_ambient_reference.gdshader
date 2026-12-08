shader_type canvas_item;
// Preserve default CanvasItem normal/specular and light processing.
// Mask is low-frequency ambient coverage, not the artwork resolution.
uniform sampler2D indoor_mask : filter_linear, repeat_disable;
uniform vec2 world_extent = vec2(3600.0, 2640.0);
uniform vec3 indoor_gain = vec3(1.0);
varying vec2 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float covered = texture(indoor_mask, clamp(world_at / world_extent, vec2(0.0), vec2(1.0))).r;
	COLOR.rgb *= mix(vec3(1.0), indoor_gain, covered);
}
