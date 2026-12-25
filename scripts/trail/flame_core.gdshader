shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

void fragment() {
	vec2 p = UV;
	float turbulence = sin(p.y * 27.0 - TIME * 15.2 + cos(p.x * 21.0 + TIME * 3.8) * 1.7);
	turbulence += sin(p.x * 57.0 + TIME * 12.0 + sin(p.y * 14.0) * 2.1) * 0.39;
	float fire = smoothstep(-0.38, 0.97, turbulence);
	float edge = pow(1.0 - max(dot(normalize(NORMAL), VIEW), 0.0), 2.1);
	vec3 gradient = mix(vec3(1.0,0.23,0.025), vec3(1.0,0.82,0.25), fire);
	gradient = mix(gradient, vec3(1.0,0.98,0.78), fire * (1.0 - edge) * 0.80);
	ALBEDO = mix(gradient, vec3(1.0,0.29,0.037), edge * 0.35);
}
