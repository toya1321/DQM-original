shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, unshaded;

uniform float daylight : hint_range(0, 1) = 1.0;

void fragment() {
	float slip = sin(UV.x * 53.0 - TIME * 19.3 + sin(UV.y * 13.0) * 1.7);
	float veil = cos(UV.x * 133.0 - TIME * 23.0 + UV.y * 37.0);
	float beads = pow(max(0.0, slip * veil), 4.3);
	float angle = abs(dot(normalize(VIEW), NORMAL));
	float highlight = 0.28 + 0.53 * pow(angle, 3.2);
	ALBEDO = mix(vec3(0.33, 0.61, 0.68), vec3(0.83, 0.98, 1.0), min(highlight + beads * 0.5, 1.0))
		* mix(0.57, 1.0, daylight);
	ALPHA = (highlight * 0.71 + beads * 0.23) * (1.0 - smoothstep(0.93, 1.0, UV.x));
}
