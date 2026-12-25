shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 ray = UV * 2.0 - 1.0;
	float distance = length(ray);
	float theta = atan(ray.y, ray.x);
	float spokes = pow(max(0.0, cos(theta * 9.0 + 0.38)), 13.0);
	float major = pow(abs(cos(theta + 0.75)), 22.0) + pow(abs(sin(theta + 0.75)), 20.0) * 0.65;
	float corona = 1.0 - smoothstep(0.04, 1.02, distance);
	float core = exp(-distance * distance * 30.0);
	float shell = exp(-76.0 * abs(distance - (0.12 + progress * 0.76))) * progress;
	float rays = (0.79 * spokes + 0.35 * major) * pow(corona, 1.23);
	ALBEDO = mix(vec3(0.15, 0.57, 1.0), vec3(0.82, 0.98, 1.0), clamp(core + rays * 0.55, 0.0, 1.0));
	ALPHA = clamp(core + rays + 0.22 * corona + 0.32 * shell, 0.0, 1.0) * (1.0 - progress);
}
