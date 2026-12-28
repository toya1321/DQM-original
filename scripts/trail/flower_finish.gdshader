shader_type spatial;
render_mode cull_disabled, diffuse_burley;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float bend = sin(TIME * 2.15 + world.x * 0.79 + world.z * 0.64);
	float flutter = sin(TIME * 4.1 + world.x * 1.6);
	VERTEX.x += (bend + flutter * 0.21) * 0.030 * UV2.x;
	VERTEX.z += bend * 0.018 * UV2.x;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = ALBEDO * mix(0.026, 0.134, UV2.y);
	ROUGHNESS = mix(0.80, 0.62, UV2.y);
	SPECULAR = 0.26;
}
