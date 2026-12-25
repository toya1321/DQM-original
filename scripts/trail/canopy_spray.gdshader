shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D foliage_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.72 + world.x * 0.166 + world.z * 0.219);
	VERTEX += vec3(wind * 0.030, wind * 0.004, wind * 0.013);
}

void fragment() {
	vec4 leaves = texture(foliage_map, UV);
	float shade = mix(0.73, 1.07, smoothstep(0.12, 0.98, UV.y));
	ALBEDO = leaves.rgb * COLOR.rgb * shade;
	EMISSION = ALBEDO * 0.14;
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
	ALPHA = leaves.a;
	ALPHA_SCISSOR_THRESHOLD = 0.43;
}
