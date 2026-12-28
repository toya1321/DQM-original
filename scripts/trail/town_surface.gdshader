shader_type spatial;

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform int paint_type = 0;
uniform bool use_instance_tint = false;

varying vec3 position_world;
varying vec3 paint_position;
varying vec3 paint_normal;

void vertex() {
	paint_position = VERTEX;
	paint_normal = NORMAL;
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 sample_surface(vec3 point, vec3 weights, float frequency) {
	return texture(albedo, point.zy * frequency).rgb * weights.x
		+ texture(albedo, point.xz * frequency).rgb * weights.y
		+ texture(albedo, point.xy * frequency).rgb * weights.z;
}

void fragment() {
	vec3 weights = pow(abs(normalize(paint_normal)), vec3(6.0));
	weights /= max(dot(weights, vec3(1.0)), 0.01);
	vec3 variation_point = position_world * vec3(0.71, 1.0, 0.71);
	vec3 pigment = use_instance_tint ? tint.rgb * COLOR.rgb : tint.rgb;
	vec3 color = pigment;
	if (paint_type == 1 || paint_type == 2) {
		color = sample_surface(position_world, weights, 0.32) * mix(vec3(1.0), pigment, 0.67);
	} else if (paint_type == 3 || paint_type == 4) {
		float frequency = paint_type == 3 ? 0.48 : 0.38;
		vec3 painted = sample_surface(variation_point, weights, frequency);
		float damp = smoothstep(0.10, 0.65, position_world.y);
		float stain = paint_type == 4 && weights.y < 0.4 ? mix(0.70, 1.0, damp) : 1.0;
		color = painted * mix(vec3(1.0), pigment, 0.48) * stain;
	} else if (paint_type == 5 || paint_type == 6) {
		float frequency = paint_type == 5 ? 0.48 : 0.59;
		vec3 painted = sample_surface(paint_position + vec3(0.23), weights, frequency);
		color = painted * mix(vec3(1.0), pigment, paint_type == 6 ? 0.72 : 0.54);
	} else if (paint_type == 7) {
		vec2 textile = variation_point.xz * 66.0 + variation_point.xy * 14.0;
		float thread = sin(textile.x) * sin(textile.y);
		color *= 0.93 + thread * 0.066;
	}
	float soft_wear = sin(variation_point.x * 2.2 + variation_point.z * 1.71 + variation_point.y * 2.7);
	ALBEDO = color * (0.976 + 0.024 * soft_wear);
	if (paint_type >= 3 && paint_type <= 6) {
		float relief = dot(color, vec3(0.299, 0.587, 0.114)) * (paint_type == 4 ? 0.012 : 0.045);
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2));
	}
	ROUGHNESS = paint_type == 6 ? 0.82 : 0.95;
	SPECULAR = 0.25;
}
