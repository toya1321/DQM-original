shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D marble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float daylight = 1.0;
uniform vec3 sunward = vec3(-0.75, 0.47, 0.39);
uniform vec4 sun_glow : source_color = vec4(1.0, 0.80, 0.52, 1.0);
varying vec3 world_position;

float stone_hash(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz / 2.05;
	vec2 tile_pos = (p + vec2(0.31, 0.14)) / 1.09;
	vec2 tile_id = floor(tile_pos);
	vec2 chip = fract(tile_pos);
	float gap = min(min(chip.x, chip.y), min(1.0 - chip.x, 1.0 - chip.y));
	float check = mod(tile_id.x + tile_id.y, 2.0);
	float seed = stone_hash(tile_id);
	vec3 stone = mix(vec3(0.76, 0.70, 0.61), vec3(0.24, 0.29, 0.37), check) * mix(0.86, 1.09, seed);
	float veins = texture(marble, (chip + vec2(seed, 1.0 - seed) * 1.138) * 0.32).r;
	float feather = max(0.006, min(0.026, fwidth(gap)));
	float seam = 1.0 - smoothstep(0.012 - feather * 0.5, 0.012 + feather, gap);
	float bevel = smoothstep(0.008, 0.032, gap);
	ALBEDO = mix(stone * (0.72 + 0.33 * veins) * (0.88 + bevel * 0.12), vec3(0.170, 0.145, 0.128), seam * 0.96);
	ROUGHNESS = mix(0.48 + seed * 0.16, 0.90, seam);
	SPECULAR = 0.35;
	// Trace the ray back from the tile to the clerestory aperture.
	float side = sunward.x <= 0.0 ? -1.0 : 1.0;
	if (abs(p.x) < 10.46 && daylight > 0.01) {
		float travel = (10.48 - p.x * side) / max(0.29, abs(sunward.x));
		float y = (travel * max(0.22, sunward.y) * 1.20 - 5.58) / 3.86;
		float z = p.y + sunward.z * travel * 0.75;
		float band = floor((z + 10.95) / 3.58);
		float u = fract((z + 10.95) / 3.58) - 0.5;
		float arch = 0.72 + 0.28 * sqrt(max(0.0, 1.0 - pow(u / 0.345, 2.0)));
		float glass = (1.0 - smoothstep(0.294, 0.365, abs(u))) * smoothstep(-0.065, 0.044, y)
			* (1.0 - smoothstep(arch - 0.05, arch + 0.06, y)) * step(0.0, band) * step(band, 2.0);
		vec2 lead = fract(vec2(u * 7.6 + y * 3.3, -u * 7.6 + y * 3.3));
		float edge = min(min(lead.x, 1.0 - lead.x), min(lead.y, 1.0 - lead.y));
		float screen = smoothstep(0.038, 0.129, edge);
		float motif = 1.0 - smoothstep(0.13, 0.26, length(vec2(u * 1.24, (y - 0.72) * 0.62)));
		vec3 cobalt = mix(vec3(0.18, 0.34, 0.93), vec3(0.27, 0.64, 0.87), step(0.51, stone_hash(floor(vec2(u * 11.0, y * 7.0)))));
		vec3 tint = mix(cobalt, vec3(1.0, 0.64, 0.20), motif);
		float strength = daylight * smoothstep(0.23, 0.57, abs(sunward.x));
		EMISSION = (sun_glow.rgb * 0.083 + tint * 0.74) * glass * strength * mix(0.32, 1.0, screen) * (0.52 + 0.48 * (1.0 - check * 0.34));
	}
}
