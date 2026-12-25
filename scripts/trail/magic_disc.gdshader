shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;

uniform vec4 tone : source_color = vec4(0.32, 1.0, 0.68, 1.0);
uniform float opacity = 1.0;
uniform float phase = 0.0;
uniform bool shock = false;

float stroke(float x, float width) {
	return 1.0 - smoothstep(0.0, width, abs(x));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float distance_to_center = length(p);
	float angle = atan(p.y, p.x) + phase;
	float large_ring = stroke(distance_to_center - 0.82, 0.039);
	float small_ring = stroke(distance_to_center - 0.58, 0.027);
	float contour = cos(angle * 6.0);
	float braid = stroke(distance_to_center - (0.66 + 0.10 * contour), 0.035);
	float glyphs = smoothstep(0.80, 0.99, cos(angle * 16.0))
		* stroke(distance_to_center - 0.914, 0.048);
	float inner = stroke(distance_to_center - (0.24 + 0.13 * abs(cos(angle * 3.0))), 0.024);
	float outline = large_ring * 0.76 + small_ring * 0.55 + braid * 0.40 + glyphs * 0.86 + inner * 0.42;
	float falloff = (1.0 - smoothstep(0.12, 0.99, distance_to_center)) * 0.14;
	if (shock) {
		float edge = stroke(distance_to_center - 0.84 + cos(angle * 8.0) * 0.024, 0.16);
		outline = edge * (0.66 + cos(angle * 15.0) * 0.22);
	}
	ALBEDO = mix(tone.rgb, vec3(1.0,0.97,0.81), min(outline * 0.39, 0.7));
	ALPHA = min(outline + falloff, 1.0) * opacity;
}
