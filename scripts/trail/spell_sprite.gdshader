shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;

uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 1.0;
uniform int shape = 0;

void vertex() {
	vec3 scale = vec3(length(MODELVIEW_MATRIX[0].xyz), length(MODELVIEW_MATRIX[1].xyz), length(MODELVIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = mat4(vec4(scale.x,0,0,0), vec4(0,scale.y,0,0), vec4(0,0,scale.z,0), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft_edge = 1.0 - smoothstep(0.14, 0.98, r);
	float core = exp(-r * r * 12.0);
	float ray = exp(-abs(p.x) * 14.0 - abs(p.y) * 2.9) + exp(-abs(p.y) * 17.0 - abs(p.x) * 3.6);
	float lobe = 1.0 - smoothstep(0.10, 0.91, length(p + vec2(sin(p.y * 7.8 + TIME * 11.0) * 0.12, 0.04)));
	float alpha = (core * 0.69 + ray * 0.43) * soft_edge;
	if (shape == 1) {
		alpha = lobe * lobe * 0.56 + core * 0.22;
	} else if (shape == 2) {
		alpha = pow(soft_edge, 1.9) * 0.63 + core * 0.24;
	}
	ALBEDO = mix(tint.rgb * COLOR.rgb, vec3(1.0, 0.97, 0.88), core * 0.63);
	ALPHA = alpha * strength * tint.a * COLOR.a;
}
