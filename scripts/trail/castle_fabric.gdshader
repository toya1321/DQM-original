shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec4 dye : source_color = vec4(0.24, 0.034, 0.054, 1.0);
uniform bool insignia = false;

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x - 0.5, (uv.y - 0.48) * 1.62);
	float r = length(p);
	float angle = atan(p.y, p.x);
	float thread = 0.95 + 0.07 * sin(uv.x * 850.0) * sin(uv.y * 1510.0);
	float distance_to_edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float trim = 1.0 - smoothstep(0.007, 0.013, abs(distance_to_edge - 0.042));
	float sun = 0.0;
	if (insignia) {
		float rays = 0.118 + cos(angle * 8.0) * 0.062 + cos(angle * 16.0) * 0.016;
		sun = max(1.0 - smoothstep(rays, rays + 0.008, r), 1.0 - smoothstep(0.006, 0.013, abs(r - 0.244)));
	}
	float gold = clamp(trim * 0.78 + sun, 0.0, 1.0);
	float creases = 0.92 + 0.090 * sin(uv.x * 26.0);
	ALBEDO = mix(dye.rgb * creases, vec3(0.68, 0.36, 0.09), gold) * thread;
	ROUGHNESS = mix(0.82, 0.57, gold);
	METALLIC = gold * 0.22;
}
