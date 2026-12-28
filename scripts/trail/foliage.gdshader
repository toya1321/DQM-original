shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float sway : hint_range(0.0, 0.25) = 0.036;
uniform float blade = 0.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.72 + world.x * 0.166 + world.z * 0.219);
	float flutter = sin(TIME * 3.21 + world.x * 0.902 - world.z * 0.727);
	VERTEX.x += (wind + flutter * 0.33) * sway * UV2.x;
	VERTEX.z += wind * sway * 0.46 * UV2.x;
}

void fragment() {
	float center = abs(UV.x - 0.5);
	float fine = max(fwidth(UV.x), fwidth(UV.y));
	float midrib = (1.0 - smoothstep(0.018, 0.061, center)) * (1.0 - smoothstep(0.025, 0.13, fine));
	float veins = sin((UV.y - center * 0.31) * 51.0);
	float lateral = smoothstep(0.39, 0.94, veins) * (1.0 - smoothstep(0.025, 0.082, fine));
	float base = mix(0.70 - 0.18 * blade, 1.11, smoothstep(0.02, 0.86, UV.y));
	base += midrib * 0.17 + lateral * (0.062 - blade * 0.035);
	ALBEDO = COLOR.rgb * base;
	// A little light comes through the thin leaves, even when they face away from the sun.
	EMISSION = ALBEDO * mix(0.048, 0.024 + 0.022 * UV.y, blade);
	ROUGHNESS = 0.84 - midrib * 0.12;
	SPECULAR = 0.22;
}
