shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float radius = 3.4;
uniform float tier = 0.0;
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
varying vec2 basin;

void vertex() {
	basin = VERTEX.xz;
}

void fragment() {
	vec2 p = basin;
	float r = length(p);
	float t = TIME;
	float phase = atan(p.y, p.x);
	float wave1 = sin(r * 17.0 - t * 6.8 + sin(phase * 5.0) * 0.47);
	float wave2 = sin(dot(p, vec2(11.3, 7.7)) - t * 3.6);
	float wave3 = cos(dot(p, vec2(-9.4, 14.1)) + t * 4.7);
	float interference = wave1 * 0.46 + wave2 * wave3 * 0.54;
	float under = 1.0 - smoothstep(radius * 0.53, radius * 0.98, r);
	float facing = pow(1.0 - clamp(abs(dot(normalize(VIEW), NORMAL)), 0.0, 1.0), 3.2);
	vec3 teal = mix(vec3(0.10, 0.34, 0.36), vec3(0.015, 0.14, 0.19), under * 0.69);
	vec3 reflection = mix(vec3(0.16, 0.27, 0.43), vec3(0.38, 0.67, 0.79), daylight);
	float tiles = (1.0 - smoothstep(0.012, 0.054, abs(fract(p.x * 4.8 - interference * 0.036) - 0.5)))
		+ (1.0 - smoothstep(0.012, 0.054, abs(fract(p.y * 4.8 + interference * 0.036) - 0.5)));
	float pool_ring = tier < 0.5 ? 2.32 : (tier < 1.5 ? 1.12 : 0.21);
	float foam_spots = pow(abs(cos(phase * (tier < 0.5 ? 2.0 : 3.0))), 13.0)
		* (1.0 - smoothstep(0.0, 0.19, abs(r - pool_ring)));
	float lace = pow(clamp(interference * 0.72 + 0.35, 0.0, 1.0), 5.0);
	float ripple = 0.5 + 0.5 * sin(r * 63.0 - t * 9.1 + phase * 1.35);
	vec3 paint = mix(teal * (0.94 - 0.08 * tiles + interference * 0.09), reflection, facing * 0.77);
	paint += (vec3(0.28, 0.58, 0.57) * lace * (0.12 + daylight * 0.31) + foam_spots * ripple * vec3(0.18, 0.31, 0.31));
	float normal_warp = 0.023 * wave1 + 0.035 * wave2 + 0.040 * wave3;
	NORMAL = normalize(NORMAL + vec3(dFdx(normal_warp), dFdy(normal_warp), 0.0) * 0.45);
	ALBEDO = paint * mix(0.61, 1.0, daylight);
	ROUGHNESS = 0.19 + 0.11 * (1.0 - abs(interference));
	SPECULAR = 0.54;
}
