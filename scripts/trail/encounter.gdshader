shader_type canvas_item;
render_mode unshaded;

uniform sampler2D field_view : filter_linear, repeat_disable;
uniform vec2 center = vec2(0.5, 0.52);
uniform float phase : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 ray = UV - center;
	float push = smoothstep(0.0, 0.80, phase);
	vec2 sample_uv = center + ray * (1.0 - 0.18 * push);
	float streak = 0.22 * smoothstep(0.0, 0.7, phase);
	vec3 field = vec3(0.0);
	for (int tap = 0; tap < 9; tap++) {
		field += texture(field_view, sample_uv - ray * streak * (float(tap) - 4.0) / 4.0).rgb;
	}
	vec3 tinted = (field / 9.0) * mix(vec3(1.0), vec3(1.12, 1.01, 0.85), push);
	COLOR = vec4(mix(tinted, vec3(0.09, 0.14, 0.13), smoothstep(0.76, 1.0, phase)), 1.0);
}
