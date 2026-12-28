shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D meadow_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_detail : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D village_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying float paving;
varying float city_stone;
varying vec2 landform;
uniform sampler2D city_paving : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D capital_grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec4 ground_weights;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_weights = COLOR;
	paving = UV2.x;
	city_stone = UV2.y;
	landform = UV;
}

float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0)), f.x), f.y
	);
}

void fragment() {
	vec2 ground = world.xz;
	float macro = value_noise(ground * 0.046);
	float patches = value_noise(ground * 0.18 + 9.8);
	float edge = value_noise(ground * 1.28);
	vec2 warp = vec2(patches - 0.5, macro - 0.5) * 0.23;

	vec3 geometric_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float slope = abs(geometric_normal.y);
	float steep = 1.0 - smoothstep(0.21, 0.84, slope);
	float path = smoothstep(0.04, 0.92, ground_weights.x + (edge - 0.5) * 0.44);
	float bank = smoothstep(0.04, 0.95, ground_weights.y + (edge - 0.5) * 0.32);
	float cliff_band = smoothstep(0.08, 0.72, ground_weights.z + (edge - 0.5) * 0.13);
	float rock = max(steep * 0.97, cliff_band * 0.98);
	float woodland = smoothstep(0.04, 0.9, ground_weights.w + (patches - 0.5) * 0.46);

	vec2 meadow_uv = ground * 0.54 + warp;
	vec3 color = texture(meadow_albedo, meadow_uv).rgb;
	vec4 material = texture(meadow_detail, meadow_uv);
	// Use a second rotated sheet at a different scale. Large grassy slopes stay varied.
	vec2 broad_grass = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * ground * 0.15 + 0.39;
	color = mix(color, texture(meadow_albedo, broad_grass).rgb, 0.23 + macro * 0.28);
	float dry = smoothstep(49.0, 88.0, world.x) * (1.0 - smoothstep(-27.0, -12.0, world.z));
	color *= mix(vec3(0.73, 0.82, 0.73), vec3(0.87, 0.81, 0.64), dry);
	color *= mix(0.72, 1.08, smoothstep(0.18, 0.81, patches));

	if (woodland > 0.01) {
		vec2 uv = ground * 0.43 - warp * 0.62;
		color = mix(color, texture(forest_albedo, uv).rgb * vec3(0.78, 0.87, 0.81), woodland);
		material = mix(material, texture(forest_detail, uv), woodland);
	}
	if (path > 0.01) {
		vec2 uv = ground * 0.48 + warp * 0.50;
		vec3 earth = texture(trail_albedo, uv).rgb;
		earth *= mix(vec3(0.79, 0.76, 0.71), vec3(0.96, 0.93, 0.88), macro);
		color = mix(color, earth, path);
		material = mix(material, texture(trail_detail, uv), path);
	}
	if (bank > 0.01) {
		vec2 uv = ground * 0.54;
		color = mix(color, texture(gravel_albedo, uv).rgb * vec3(0.88, 0.95, 0.93), bank);
		material = mix(material, texture(gravel_detail, uv) * vec4(1.0, 1.0, 1.0, 0.83), bank);
	}

	// The same fine grain reads as dry sediment inland and compact wet sand at the coast.
	float sand = max(smoothstep(0.12, 0.88, landform.x), landform.y * 0.83) * smoothstep(0.42, 0.82, slope);
	if (sand > 0.012) {
		vec2 sand_uv = ground * 0.88 + warp * 0.31;
		float grain = texture(trail_albedo, sand_uv).g;
		vec4 grit = texture(trail_detail, sand_uv);
		float wet = landform.x * (1.0 - smoothstep(0.95, 1.95, world.y));
		vec3 sand_dry = mix(vec3(0.71, 0.61, 0.43), vec3(0.84, 0.78, 0.66), landform.x);
		vec3 sand_color = mix(sand_dry, sand_dry * vec3(0.58, 0.64, 0.71), wet);
		color = mix(color, sand_color * (0.78 + grain * 0.25 + patches * 0.15), sand);
		material = mix(material, vec4(mix(vec2(0.5), grit.rg, 0.48), grit.b, mix(0.93, 0.59, wet)), sand);
	}

	if (paving > 0.002) {
		vec2 uv = ground * 0.40 + warp * 0.42;
		vec3 stone_color = texture(village_stone, uv).rgb;
		float stone_gray = dot(stone_color, vec3(0.21, 0.72, 0.07));
		stone_color = mix(stone_color, vec3(stone_gray), 0.15) * vec3(0.70, 0.66, 0.58);
		float tile_mix = smoothstep(0.11, 0.91, paving + (edge - 0.50) * 0.38);
		color = mix(color, stone_color, tile_mix);
		material = mix(material, texture(gravel_detail, uv), tile_mix * 0.62);
	}

	if (city_stone > 0.003) {
		vec2 uv = ground / 4.6 + warp * 0.03;
		vec3 slab = texture(city_paving, uv).rgb * (0.86 + 0.28 * texture(capital_grain, ground * 0.07).r) * 0.86;
		float cover = smoothstep(0.05,0.91,city_stone+0.16*(edge-0.5));
		color = mix(color,slab,cover);
		material = mix(material,vec4(0.50,0.50,0.0,0.92),cover);
	}

	vec3 bump = vec3(material.r * 2.0 - 1.0, 0.0, material.g * 2.0 - 1.0);
	float roughness = material.a;
	if (rock > 0.01) {
		// Project on both vertical faces so cliff textures do not smear down the slope.
		vec2 uv_x = vec2(world.z, -world.y) * 0.24 + warp * 0.94;
		vec2 uv_z = vec2(world.x, -world.y) * 0.24 - warp * 0.94;
		float facing = smoothstep(-0.29, 0.29, abs(geometric_normal.z) - abs(geometric_normal.x));
		vec3 rock_color = mix(texture(cliff_albedo, uv_x).rgb, texture(cliff_albedo, uv_z).rgb, facing);
		vec4 dx = texture(cliff_detail, uv_x);
		vec4 dz = texture(cliff_detail, uv_z);
		rock_color *= mix(0.68, 1.0, mix(dx.b, dz.b, facing));
		vec3 bump_x = vec3(0.0, 1.0 - dx.g * 2.0, dx.r * 2.0 - 1.0);
		vec3 bump_z = vec3(dz.r * 2.0 - 1.0, 1.0 - dz.g * 2.0, 0.0);
		vec2 cap_uv = ground * 0.32 + warp * 0.37;
		float cap = smoothstep(0.59, 0.96, slope);
		vec4 cap_detail = texture(gravel_detail, cap_uv);
		rock_color = mix(rock_color, texture(gravel_albedo, cap_uv).rgb, cap);
		vec3 cap_bump = vec3(cap_detail.r * 2.0 - 1.0, 0.0, cap_detail.g * 2.0 - 1.0);
		float cool = 1.0 - smoothstep(-191.0, -148.0, world.z);
		rock_color *= mix(vec3(0.94, 0.86, 0.76), vec3(0.79, 0.87, 0.94), cool);
		rock_color *= mix(vec3(1.0), vec3(1.16, 0.88, 0.68), landform.y * 0.82);
		rock_color *= mix(vec3(1.0), vec3(0.70, 0.83, 0.96), landform.x * 0.69);
		float strata = world.y * 0.52 + patches * 0.17 + macro * 0.24;
		float seam = 1.0 - smoothstep(0.03, 0.16, abs(fract(strata) - 0.54));
		rock_color *= 1.0 - seam * 0.19 * (1.0 - cap);
		color = mix(color, rock_color, rock);
		bump = mix(bump, mix(mix(bump_x, bump_z, facing), cap_bump, cap), rock);
		roughness = mix(roughness, mix(mix(dx.a, dz.a, facing), cap_detail.a, cap), rock);
	}

	vec3 tangent_bump = bump - geometric_normal * dot(bump, geometric_normal);
	float close_detail = 1.0 - smoothstep(25.0, 112.0, length(VERTEX));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * tangent_bump * close_detail * mix(0.39, 0.68, rock));
	float luma = dot(color, vec3(0.21, 0.72, 0.07));
	ALBEDO = mix(vec3(luma), color, 0.96) * mix(0.84, 1.07, macro * 0.78 + patches * 0.22);
	ROUGHNESS = clamp(mix(0.86, roughness, mix(0.46, 0.84, max(bank, rock))), 0.55, 0.98);
	SPECULAR = mix(0.13, 0.29, max(bank, rock));
}
