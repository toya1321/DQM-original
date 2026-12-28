shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool pond = false;
uniform bool coast = false;
uniform float daylight = 1.0;
uniform float sky_warmth = 0.0;
uniform vec3 sky_sun = vec3(-0.35,0.78,0.43);
uniform vec2 falls_center = vec2(123.7, -149.0);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 scene_position(vec2 uv, float depth, mat4 inverse_projection) {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
	#else
		vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
	#endif
	vec4 view_position = inverse_projection * vec4(ndc, 1.0);
	return view_position.xyz / view_position.w;
}

vec2 ripple_gradient(vec2 coord, float time, float roughness) {
	vec2 a = vec2(0.83, 1.12);
	vec2 b = vec2(-1.91, 2.58);
	vec2 c = vec2(4.79, -3.64);
	float primary = dot(coord, a) + time;
	float secondary = dot(coord, b) + time * 1.53 + sin(primary * 0.72) * 0.78;
	float detail = dot(coord, c) - time * 2.4 + sin(secondary) * 0.82;
	return (a * cos(primary) * 0.028 + b * cos(secondary) * 0.013 + c * cos(detail) * 0.006) * roughness;
}

float caustics(vec2 p, float time) {
	vec2 a = vec2(sin(p.y * 1.4 + time * 0.59), cos(p.x * 1.7 - time * 0.45)) * 0.48;
	float first = abs(sin(dot(p + a, vec2(1.78, 2.41))));
	vec2 b = vec2(cos(p.x * 0.84 + time * 0.42), sin(-p.y + time * 0.63)) * 0.36;
	float second = abs(sin(dot(p + b, vec2(2.74, -1.54)) - time * 0.35));
	return pow(1.0 - min(first, second), 6.0) * (0.5 + max(first, second) * 0.5);
}

void fragment() {
	vec2 pos = world_position.xz;
	float time = TIME * (pond ? 0.62 : 1.27);
	float impact = pond ? 0.0 : 1.0 - smoothstep(1.6, 10.0, distance(pos, falls_center));
	float view_distance = length(VERTEX);
	float detail = 1.0 - smoothstep(29.0, 121.0, view_distance);
	vec2 slope = ripple_gradient(pos, time, mix(1.0, 1.58, impact)) * (0.48 + detail * 0.52);
	vec3 surface_normal = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 world_view = normalize(mat3(INV_VIEW_MATRIX) * VIEW);

	// Read the solid terrain beneath the water and attenuate its color by depth.
	// Reject offset samples in front of the surface so banks do not bleed into it.
	float raw = texture(scene_depth, SCREEN_UV).r;
	vec3 unshifted = scene_position(SCREEN_UV, raw, INV_PROJECTION_MATRIX);
	vec3 ground = (INV_VIEW_MATRIX * vec4(unshifted, 1.0)).xyz;
	float depth = max(world_position.y - ground.y, 0.0);
	vec2 bend = (mat3(VIEW_MATRIX) * vec3(slope.x, 0.0, slope.y)).xy;
	vec2 sample_uv = clamp(SCREEN_UV + bend * (0.014 + min(depth, 2.5) * 0.006) * detail, 0.001, 0.999);
	float shifted_raw = texture(scene_depth, sample_uv).r;
	vec3 shifted = scene_position(sample_uv, shifted_raw, INV_PROJECTION_MATRIX);
	vec3 shifted_ground = (INV_VIEW_MATRIX * vec4(shifted, 1.0)).xyz;
	if (shifted.z < VERTEX.z - 0.025 && shifted_ground.y < world_position.y - 0.04) {
		ground = shifted_ground;
	} else {
		sample_uv = SCREEN_UV;
	}
	vec3 bed = texture(scene_color, sample_uv).rgb;
	float light_pattern = caustics(ground.xz, time);
	float caustic_depth = smoothstep(0.05, 0.29, depth) * (1.0 - smoothstep(1.5, 3.1, depth));
	bed += vec3(0.20, 0.27, 0.20) * light_pattern * caustic_depth * detail * daylight;
	bed *= vec3(0.88, 1.03, 0.98);
	float absorption = 1.0 - exp(-depth * (pond ? 0.42 : 0.60));
	vec3 shallows = coast ? vec3(0.16, 0.53, 0.62) : vec3(0.16, 0.42, 0.35);
	vec3 deep = coast ? vec3(0.028, 0.24, 0.42) : vec3(0.028, 0.17, 0.22);
	vec3 tint = mix(shallows, deep, smoothstep(0.15, 3.15, depth));
	tint *= mix(vec3(0.34,0.42,0.63), vec3(1.0), daylight);
	vec3 transmitted = mix(bed, tint, absorption);

	// Sky color and low, white glints change with the viewing angle and ripples.
	float fresnel = 0.055 + 0.76 * pow(1.0 - clamp(dot(surface_normal, world_view), 0.0, 1.0), 4.2);
	vec3 bounce = reflect(-world_view, surface_normal);
	vec3 sky = mix(vec3(0.45, 0.65, 0.80), vec3(0.10, 0.38, 0.67), smoothstep(0.0, 0.86, bounce.y));
	float cloud = sin(bounce.x * 16.1 + bounce.z * 13.1 + sin(bounce.z * 21.0) * 0.72);
	sky = mix(sky, vec3(0.83, 0.88, 0.82), smoothstep(0.67, 1.0, cloud) * 0.22);
	sky = mix(sky * vec3(0.23,0.30,0.49), sky, daylight);
	sky = mix(sky, vec3(0.74,0.42,0.29), sky_warmth * 0.42);
	vec3 sunlight = normalize(sky_sun);
	float gloss = pow(max(0.0, dot(surface_normal, normalize(world_view + sunlight))), 105.0);
	vec3 water = mix(transmitted, sky, fresnel) + gloss * vec3(0.58, 0.55, 0.42) * mix(0.17, 1.0, daylight);
	float ripple_crest = sin(dot(pos, vec2(2.63, -2.18)) + time * 0.96);
	float ripple_shine = sin(dot(pos, vec2(1.34, 4.72)) + time * 1.37 + ripple_crest + sin(pos.x * 0.93 - pos.y * 0.72) * 2.27);
	float sparkles = smoothstep(0.88, 1.0, ripple_crest * ripple_shine) * (0.04 + fresnel * 0.14);
	water += vec3(0.65, 0.88, 0.94) * sparkles * detail * smoothstep(0.06, 0.47, depth) * mix(0.15, 1.0, daylight);

	// Depth along the actual shore anchors the foam to stones and bends in the river.
	float lacing = sin(pos.x * 2.9 + pos.y * 4.2 + time * 1.56 + sin(pos.y * 7.2) * 1.4);
	float seam = 1.0 - smoothstep(0.015, 0.15, abs(depth - (0.065 + lacing * 0.016)));
	float broken = smoothstep(0.06, 0.925, lacing);
	float shore_foam = seam * broken * (pond ? 0.14 : 0.44);
	if (coast) {
		float runup = sin(pos.y * 0.72 + time * 1.52 + sin(pos.y * 0.29) * 0.84);
		float wave_lace = 1.0 - smoothstep(0.032, 0.15, abs(depth - (0.18 + runup * 0.105)));
		shore_foam = max(shore_foam, wave_lace * mix(0.15, 0.70, broken));
	}
	float churn = caustics(pos * 1.4, time * 1.28);
	float foam = max(shore_foam, impact * (0.24 + 0.63 * churn));
	ALBEDO = mix(water, vec3(0.83, 0.91, 0.85) * mix(vec3(0.30,0.38,0.53), vec3(1.0), daylight), clamp(foam, 0.0, 0.88));
	ALPHA = 1.0;
}
