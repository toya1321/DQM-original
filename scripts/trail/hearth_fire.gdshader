shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float variation = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(112.53, 263.71));
	p += dot(p, p + 47.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 f = fract(p);
	vec2 b = floor(p);
	vec2 k = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(b), hash(b + vec2(1, 0)), k.x),
		mix(hash(b + vec2(0, 1)), hash(b + 1.0), k.x), k.y);
}

float flow(vec2 p) {
	return noise2(p) * 0.53 + noise2(p * 2.13 + 7.8) * 0.27
		+ noise2(p * 4.36 - 3.0) * 0.13 + noise2(p * 8.41) * 0.07;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float y = uv.y;
	float t = TIME + variation;
	float warp = flow(vec2(uv.x * 3.0 + variation, y * 2.6 - t * 1.45));
	float detail = flow(vec2(uv.x * 7.8, y * 4.4 - 2.7 * t));
	float x = uv.x - 0.5 + (warp - 0.44) * (0.08 + y * 0.77);
	float width = 0.39 * pow(max(1.0 - y, 0.0), 0.82);
	float broken = y * (detail - 0.48) * 1.63;
	float tongue = width - abs(x) - y * y * 0.11 + broken;
	float flame = smoothstep(-0.047, 0.051, tongue)
		* smoothstep(0.008, 0.07, y)
		* (1.0 - smoothstep(0.80, 0.99, y));
	float white_hot = smoothstep(0.17, 0.61, 1.0 - y - abs(x) * 1.6 + (detail - 0.63) * 0.91);
	vec3 heat = mix(vec3(0.91, 0.117, 0.010), vec3(1.0, 0.49, 0.039), clamp((1.0 - y) * detail * 1.85, 0.0, 1.0));
	heat = mix(heat, vec3(1.0, 0.86, 0.52), white_hot * (1.0 - y) * 0.88);
	float smoke = smoothstep(0.66, 0.91, y) * (1.0 - smoothstep(0.93, 0.995, y))
		* (1.0 - smoothstep(0.0, 0.23, abs(x))) * smoothstep(0.46, 0.72, detail) * 0.11;
	ALBEDO = mix(vec3(0.166, 0.108, 0.078), heat * (0.90 + white_hot * 0.27), flame / max(flame + smoke, 0.001));
	ALPHA = clamp(flame * 0.94 + smoke, 0.0, 0.96);
}
