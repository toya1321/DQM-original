shader_type spatial;

uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	vec2 bark_uv = UV * vec2(1.0, 1.25);
	vec4 detail = texture(detail_map, bark_uv);
	ALBEDO = texture(albedo_map, bark_uv).rgb * COLOR.rgb;
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), detail.rgb, 0.65);
	ROUGHNESS = clamp(detail.a, 0.60, 0.97);
	SPECULAR = 0.25;
}
