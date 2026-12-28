shader_type spatial;
render_mode diffuse_burley;

const vec3 CRIMSON = vec3(0.36, 0.049, 0.085);
const vec3 GOLD = vec3(0.78, 0.55, 0.24);
varying float tread;

void vertex() {
	tread = abs(NORMAL.y);
}

float filigree(vec2 v) {
	float side = min(v.x, 1.0 - v.x);
	float line = min(abs(side - 0.043), abs(side - 0.103));
	float narrow = 1.0 - smoothstep(0.003, 0.007, line);
	float t = fract(v.y * 3.12);
	float band = 1.0 - smoothstep(0.0, 0.009, abs(side - (0.072 + 0.015 * sin(t * TAU))));
	float leaf = length(vec2((side - (0.071 + (t > 0.5 ? 0.014 : -0.015))) * 33.0, (fract(t * 2.0) - 0.58) * 1.33));
	return max(narrow, max(band, 1.0 - smoothstep(0.19, 0.28, leaf)));
}

void fragment() {
	vec2 uv = UV;
	float grain = sin(uv.x * 912.0 + sin(uv.y * 84.0)) * sin(uv.y * 165.0);
	float broad = sin(uv.y * 3.12 + sin(uv.x * TAU)) * sin(uv.x * 36.0);
	vec2 medallion = vec2((uv.x - 0.5) * 3.25, uv.y - 2.27);
	float radius = length(medallion);
	float angle = atan(medallion.y, medallion.x);
	float crown = 0.269 + 0.078 * pow(0.5 + 0.5 * cos(angle * 12.0), 2.4);
	float rays = 1.0 - smoothstep(crown - 0.006, crown + 0.012, radius);
	rays *= 0.85 + 0.15 * smoothstep(0.009, 0.027, abs(radius - 0.164));
	float wreath = 1.0 - smoothstep(0.010, 0.026, abs(radius - 0.53));
	float sprig = abs(radius - 0.53 - 0.047 * sin(angle * 30.0));
	wreath = max(wreath * 0.83, (1.0 - smoothstep(0.014, 0.026, sprig)) * smoothstep(0.17, 0.44, abs(sin(angle * 14.0))));
	wreath *= smoothstep(0.23, 0.50, abs(medallion.x)) * (1.0 - smoothstep(-0.08, 0.27, medallion.y));
	float artwork = max(filigree(uv), max(rays, wreath));
	float edge = smoothstep(0.0, 0.022, min(uv.x, 1.0 - uv.x));
	float contrast = 1.0 - smoothstep(0.0008, 0.007, fwidth(uv.x));
	ALBEDO = mix(CRIMSON * (0.86 + broad * 0.058), GOLD, artwork)
		* (0.83 + edge * 0.17 + grain * 0.067 * contrast) * mix(0.70, 1.08, tread);
	ROUGHNESS = mix(0.86, 0.68, artwork);
	SPECULAR = 0.29;
}
