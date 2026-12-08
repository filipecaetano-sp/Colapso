shader_type canvas_item;
// Preserve default CanvasItem normal/specular and light processing.
// Mask is low-frequency ambient coverage, not the artwork resolution.
uniform sampler2D indoor_mask : filter_linear, repeat_disable;
uniform vec2 world_extent = vec2(3600.0, 2640.0);
uniform vec3 indoor_gain = vec3(1.0);
uniform bool fixed_enabled = false;
uniform sampler2D fixed_lighting : filter_linear, repeat_disable;
uniform vec3 fixed_gain = vec3(1.0);
varying vec2 mask_uv;

void vertex() {
	// Affine normalization interpolates exactly across 2D triangles.
	mask_uv = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / world_extent;
}
void fragment() {
	float covered = texture(indoor_mask, mask_uv).r;
	vec3 illumination = mix(vec3(1.0), indoor_gain, covered);
	if (fixed_enabled) {
		// Fixed light irradiance is a world-space field; no source moves
		// or fades as the observer crosses the light pool ranking.
		illumination += texture(fixed_lighting, mask_uv).rgb * fixed_gain;
	}
	COLOR.rgb *= illumination;
}
