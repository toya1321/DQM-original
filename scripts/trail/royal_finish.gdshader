shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int finish;
uniform float gloss = 0.53;
uniform float metal = 0.0;
varying vec3 object_position;
varying vec3 object_normal;

void vertex() {
	object_position = VERTEX;
	object_normal = NORMAL;
}

float grain(vec3 p) {
	vec3 v = fract(p * 0.3183099 + vec3(0.13, 0.21, 0.37));
	v *= 17.0;
	return fract(v.x * v.y * v.z * (v.x + v.y + v.z));
}

void fragment() {
	vec3 p = object_position;
	vec3 n = abs(normalize(object_normal));
	vec3 w = n * n * n * n;
	w /= max(dot(w, vec3(1.0)), 0.001);
	float detail = grain(floor(p * 88.0));
	float mottling = sin(p.x * 27.0 + sin(p.z * 16.0)) * sin(p.y * 23.0 + sin(p.z * 41.0));
	vec3 shade = base.rgb * (0.94 + 0.10 * detail + 0.055 * mottling);
	if (finish == 1) {
		vec3 timber = texture(wood, p.zy * vec2(1.1, 0.54)).rgb * w.x
			+ texture(wood, p.xz * vec2(1.1, 0.55)).rgb * w.y
			+ texture(wood, p.xy * vec2(1.1, 0.54)).rgb * w.z;
		shade *= timber * 1.27 + 0.18;
	} else if (finish == 2) {
		float slip = sin(p.y * 112.0 + sin(p.x * 12.0 + p.z * 11.0) * 0.9);
		shade *= (0.95 + slip * 0.044 + sin(p.y * 39.0 + p.x * 8.0) * 0.052);
	} else if (finish == 3) {
		vec3 vein = texture(marble, p.zy * 0.62).rgb * w.x + texture(marble, p.xz * 0.62).rgb * w.y
			+ texture(marble, p.xy * 0.62).rgb * w.z;
		shade *= vein * 0.85 + 0.35;
	} else if (finish == 4) {
		float brush = sin(p.y * 260.0 + p.x * 13.0 + sin(p.z * 31.0));
		vec3 normal = normalize(NORMAL);
		vec3 reflection = reflect(-normalize(VIEW), normal);
		float plane = pow(clamp(dot(reflection, vec3(-0.38, 0.70, 0.60)), 0.0, 1.0), 4.0);
		float edge = pow(1.0 - clamp(dot(normal, normalize(VIEW)), 0.0, 1.0), 2.7);
		shade = base.rgb * (0.88 + 0.014 * brush + 0.022 * detail + 0.26 * plane + 0.21 * edge);
	} else if (finish == 5) {
		shade *= 0.94 + 0.05 * sin(p.y * 240.0) * sin(p.x * 270.0);
	} else if (finish == 8) {
		vec2 patch = vec2(p.x + p.z, p.x - p.z) * 3.7;
		vec2 seam = abs(fract(patch) - vec2(0.5));
		float thread = (1.0 - smoothstep(0.008, 0.032, min(seam.x, seam.y)));
		float embroidered = smoothstep(0.36, 0.46, length(seam)) * 0.055;
		shade *= 0.90 + 0.19 * thread + embroidered;
	} else if (finish == 9) {
		float around = atan(p.z, p.x) * 4.14;
		float row = p.y * 61.0;
		float strip = abs(sin(PI * row));
		float braid = cos(TAU * (around + floor(row) * 0.50));
		float fade = 1.0 - smoothstep(0.24, 0.78, fwidth(row));
		shade *= 1.0 + (0.14 * braid - 0.22 * (1.0 - smoothstep(0.0, 0.35, strip))) * fade;
	} else if (finish == 10) {
		float arc = atan(p.z, p.x);
		float straw = n.y > 0.48 ? length(p.xz) * 200.0 - arc * 3.0 : p.y * 291.0 + arc * 2.0;
		float fade = 1.0 - smoothstep(0.32, 1.05, fwidth(straw));
		shade *= 0.96 + sin(straw + detail * 0.87) * 0.17 * fade;
	} else if (finish == 11) {
		float ripples = sin(length(p.xz) * 36.0 - TIME * 1.5) * sin(p.x * 13.0 + p.z * 11.0 - TIME * 0.8);
		shade *= 0.67 + 0.10 * ripples;
		EMISSION = base.rgb * (0.09 + 0.03 * ripples);
	} else if (finish == 12) {
		float glint = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)),0.0,1.0), 2.1);
		shade *= 0.82 + glint * 0.82;
		EMISSION = base.rgb * 0.12;
	} else if (finish == 13) {
		float angle = atan(p.z, p.x);
		float scroll = abs(cos(angle * 6.0 + sin(p.y * 11.5) * 1.35) + sin(p.y * 13.0 + angle * 3.0) * 0.54);
		float filigree = (1.0 - smoothstep(0.025, 0.125, scroll)) * smoothstep(0.14, 0.22, p.y)
			* (1.0 - smoothstep(0.74, 0.83, p.y));
		shade *= 0.88 + 0.14 * sin(angle * 11.0 + p.y * 16.0) + 0.085 * mottling;
		shade = mix(shade, vec3(0.73, 0.52, 0.25), filigree * 0.87);
	} else if (finish == 6) {
		EMISSION = base.rgb * 2.7;
	}
	ALBEDO = shade;
	METALLIC = metal;
	ROUGHNESS = clamp(gloss + 0.10 * (detail - 0.5) + 0.045 * mottling, 0.2, 0.98);
	SPECULAR = 0.43;
}
