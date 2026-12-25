shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float rise = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float lane = UV.x * 34.0;
	float variation = fract(sin(floor(lane) * 81.768) * 2352.41);
	float thread = 1.0 - smoothstep(0.06, 0.47, abs(fract(lane) - 0.5));
	float head = 0.42 + 0.42 * variation + 0.10 * sin(TIME * 9.0 + variation * 21.0);
	float tip = 1.0 - smoothstep(head - 0.23, head + 0.14, rise);
	float flow = 0.62 + 0.38 * sin(rise * 19.0 - TIME * 16.0 + variation * 6.28);
	float taper = 1.0 - smoothstep(0.63 - rise * 0.32, 1.0, x);
	ALBEDO = mix(vec3(0.08, 0.38, 0.94), vec3(0.36, 0.83, 1.0), thread * (1.0 - rise * 0.55));
	ALPHA = tip * taper * flow * (0.21 + 0.41 * thread) * smoothstep(0.0, 0.10, rise);
}
