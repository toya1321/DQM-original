shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform float daylight = 1.0;

float turbulence(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	vec4 corner = vec4(dot(cell, vec2(127.1, 311.7)));
	corner += vec4(0.0, 127.1, 311.7, 438.8);
	vec4 grain = fract(sin(corner) * 43758.5453);
	return mix(mix(grain.x, grain.y, t.x), mix(grain.z, grain.w, t.x), t.y);
}

void fragment() {
	vec2 fall = UV;
	float time = TIME;
	float flow = fall.y * 15.4 - time * 10.2;
	float folds = turbulence(vec2(fall.x * 13.5, fall.y * 3.9 - time * 0.54));
	float offset = (folds - 0.5) * 0.052;
	float streaks = turbulence(vec2((fall.x + offset) * 36.0, flow * 0.61));
	float fine = turbulence(vec2((fall.x - offset * 0.4) * 88.0, flow * 2.5));
	float fine_fade = 1.0 - smoothstep(0.011, 0.027, fwidth(fall.x));
	float edge = min(fall.x, 1.0 - fall.x) + (streaks - 0.5) * 0.048;
	float body = smoothstep(0.008, 0.116, edge);
	float foam = smoothstep(0.69, 0.99, fall.y + (folds - 0.5) * 0.22);
	float braid = smoothstep(0.44, 0.82, streaks) * 0.19;
	float white = clamp(0.22 + streaks * 0.36 + fine * fine_fade * 0.20 + folds * 0.14 + braid + foam * 0.49, 0.13, 0.99);
	ALBEDO = mix(vec3(0.10, 0.39, 0.51), vec3(0.90, 0.97, 0.99), white);
	ALBEDO *= mix(vec3(0.32,0.41,0.58), vec3(1.0), daylight);
	ALPHA = body * (0.76 + foam * 0.21);
}
