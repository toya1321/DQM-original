shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float repeats = 0.75;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 natural = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 blend = pow(abs(natural), vec3(5.0));
	blend /= max(blend.x + blend.y + blend.z, 0.01);
	vec2 uv_x = vec2(world.z, -world.y) * repeats;
	vec2 uv_y = world.xz * repeats;
	vec2 uv_z = vec2(world.x, -world.y) * repeats;
	vec3 color = texture(albedo_map, uv_x).rgb * blend.x;
	color += texture(albedo_map, uv_y).rgb * blend.y;
	color += texture(albedo_map, uv_z).rgb * blend.z;
	vec4 dx = texture(detail_map, uv_x);
	vec4 dy = texture(detail_map, uv_y);
	vec4 dz = texture(detail_map, uv_z);
	vec3 bx = vec3(0.0, 1.0 - dx.g * 2.0, dx.r * 2.0 - 1.0);
	vec3 by = vec3(dy.r * 2.0 - 1.0, 0.0, dy.g * 2.0 - 1.0);
	vec3 bz = vec3(dz.r * 2.0 - 1.0, 1.0 - dz.g * 2.0, 0.0);
	vec3 bump = bx * blend.x + by * blend.y + bz * blend.z;
	bump -= natural * dot(bump, natural);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * bump * 0.45);
	ALBEDO = color * tint.rgb;
	ROUGHNESS = clamp(dot(vec3(dx.a, dy.a, dz.a), blend), 0.42, 0.98);
	SPECULAR = 0.26;
}
