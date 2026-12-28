shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float daylight : hint_range(0, 1) = 1.0;
uniform bool exterior = false;
uniform bool sunburst = false;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 29.11);
	return fract((q.x + q.y) * q.z);
}

vec3 enamel(float id) {
	if (id < 0.15) { return vec3(0.52, 0.086, 0.10); }
	if (id < 0.37) { return vec3(0.061, 0.22, 0.44); }
	if (id < 0.55) { return vec3(0.048, 0.39, 0.30); }
	if (id < 0.78) { return vec3(0.62, 0.29, 0.061); }
	return vec3(0.64, 0.49, 0.24);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * 3.48, uv.y * 8.6);
	vec2 grid = vec2(p.x + p.y, p.y - p.x) * 0.71;
	vec2 c = fract(grid);
	float joint = min(min(c.x, 1.0 - c.x), min(c.y, 1.0 - c.y));
	float tint = hash2(floor(grid));
	vec3 color = enamel(tint);
	float side_border = min(uv.x, 1.0 - uv.x);
	if (side_border < 0.18 || uv.y < 0.065) {
		color = mix(vec3(0.055, 0.23, 0.37), vec3(0.59, 0.35, 0.10), step(0.65, tint));
	}
	vec2 rosette = vec2((uv.x - 0.5) * 1.25, (uv.y - 0.715) * 3.4);
	float angle = atan(rosette.y, rosette.x);
	float r = length(rosette);
	float crown = 0.334 + 0.060 * cos(angle * 8.0);
	if (r < crown) {
		float segment = floor((angle / 6.283185 + 0.5) * 16.0);
		float spoke = abs(sin(angle * 8.0)) * r;
		float rim = abs(r - crown);
		joint = min(min(spoke, rim), abs(r - 0.136)) * 5.0;
		color = mix(vec3(0.78, 0.46, 0.103), enamel(hash2(vec2(segment, 3.0))), smoothstep(0.125, 0.150, r));
		if (r < 0.135) { joint = abs(r - 0.136) * 5.0; }
	}
	if (sunburst) {
		vec3 azure = mix(vec3(0.12, 0.31, 0.71), vec3(0.23, 0.58, 0.88), tint);
		float vine = abs(sin(uv.y * 17.0 - abs(uv.x - 0.5) * 17.0));
		float foliage = smoothstep(0.78, 0.99, vine) * smoothstep(0.16, 0.33, uv.y)
			* (1.0 - smoothstep(0.44, 0.58, uv.y));
		color = mix(azure, vec3(0.24, 0.60, 0.31), foliage);
		float radius = 0.283 + 0.081 * pow(0.5 + 0.5 * cos(angle * 11.0), 2.25);
		float outline = abs(r - radius);
		if (r < radius) {
			joint = min(abs(r - 0.151) * 4.5, outline * 5.4);
			color = mix(vec3(0.91, 0.48, 0.064), vec3(1.0, 0.76, 0.27), 1.0 - smoothstep(0.13, 0.31, r));
		} else {
			joint = min(joint, outline * 5.4);
		}
		if (side_border < 0.102 || uv.y < 0.052) {
			color = vec3(0.84, 0.46, 0.096) * (0.76 + 0.26 * tint);
		}
	}
	joint = min(joint, abs(side_border - 0.12) * 5.0);
	joint = min(joint, abs(uv.y - 0.065) * 12.0);
	float edge = max(fwidth(joint), 0.014);
	float came = 1.0 - smoothstep(0.065 - edge * 0.45, 0.065 + edge * 0.45, joint);
	float hammered = 0.92 + sin(uv.x * 109.0 + cos(uv.y * 180.0) * 2.5) * 0.072
		+ sin(uv.y * 227.0 + sin(uv.x * 172.0) * 1.9) * 0.050;
	float glaze = 0.89 + 0.10 * sin(p.x * 2.2 + sin(p.y * 0.78)) + 0.07 * tint;
	float bevel = smoothstep(0.065, 0.12, joint) * (1.0 - smoothstep(0.14, 0.22, joint));
	float indoor_light = mix(0.34, 0.63, daylight);
	float warm_light = (1.0 - daylight) * (0.73 + 0.15 * sin(uv.y * 6.0 + uv.x * 4.0));
	float light_through = exterior ? (0.046 + warm_light * 2.15) : indoor_light;
	vec3 warm = mix(vec3(1.0), vec3(1.0, 0.82, 0.59), (1.0 - daylight) * 0.47);
	vec3 pane = color * hammered * glaze * (1.0 + bevel * 0.15);
	vec3 lead = mix(vec3(0.039, 0.043, 0.047), vec3(0.105, 0.090, 0.073), clamp(joint / 0.065, 0.0, 1.0));
	ALBEDO = mix(pane * (0.44 + 0.45 * daylight), lead, came);
	EMISSION = pane * (1.0 - came) * light_through * warm;
	METALLIC = mix(0.02, 0.48, came);
	ROUGHNESS = mix(0.27 + (1.02 - hammered) * 0.37, 0.63, came);
	SPECULAR = mix(0.57, 0.34, came);
}
