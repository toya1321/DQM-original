shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float seed = 0.0;

void vertex() {
	vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = mat4(
		vec4(dimensions.x, 0.0, 0.0, 0.0),
		vec4(0.0, dimensions.y, 0.0, 0.0),
		vec4(0.0, 0.0, dimensions.z, 0.0),
		VIEW_MATRIX * MODEL_MATRIX[3]
	);
}

uniform float daylight = 1.0;

void fragment() {
	float time = TIME * 0.42 + seed;
	vec2 offset = vec2(sin(time) * 0.13, fract(time * 0.26) * 0.29 - 0.1);
	vec2 p = (UV - 0.5 - offset) * vec2(1.6, 2.0);
	float curl = sin(p.x * 17.0 - time * 2.2) * cos(p.y * 11.0 + time * 1.8);
	float cloud = 1.0 - smoothstep(0.04, 0.57, length(p) + curl * 0.06);
	float edge = smoothstep(0.0, 0.16, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	ALBEDO = vec3(0.85, 0.95, 0.92);
	ALBEDO *= mix(vec3(0.32,0.41,0.58), vec3(1.0), daylight);
	ALPHA = cloud * edge * 0.18;
}
