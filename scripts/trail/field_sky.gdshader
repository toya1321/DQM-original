shader_type sky;

uniform vec3 sun_direction = vec3(-0.5, 0.65, 0.36);
uniform float daylight = 0.9;
uniform float twilight = 0.12;
uniform float encounter_shade = 0.0;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1,0)), f.x),
		mix(hash21(i + vec2(0,1)), hash21(i + vec2(1,1)), f.x), f.y);
}

float clouds(vec2 p) {
	float n = noise2(p) * 0.56;
	n += noise2(p * 2.11 + vec2(15.1, -6.9)) * 0.25;
	n += noise2(p * 4.27 - vec2(8.2, 2.1)) * 0.13;
	n += noise2(p * 8.39 + 3.62) * 0.06;
	return n;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float altitude = max(direction.y, 0.0);
	float day = clamp(daylight, 0.0, 1.0);
	float sun_angle = max(dot(direction, sun_direction), 0.0);
	float low = pow(1.0 - altitude, 6.0);
	float glow = pow(sun_angle, 5.5);

	vec3 top = mix(vec3(0.024,0.044,0.105), vec3(0.038,0.34,0.80), day);
	vec3 horizon = mix(vec3(0.11,0.16,0.28), vec3(0.43,0.68,0.89), day);
	vec3 color = mix(top, horizon, low);
	color = mix(color, vec3(0.91,0.44,0.22), twilight * low * (0.30 + glow * 0.62));
	color = mix(color, horizon * 0.68, (1.0 - smoothstep(-0.47, -0.02, direction.y)));

	vec2 stars = SKY_COORDS * vec2(520.0, 290.0);
	vec2 cell = floor(stars);
	float st = hash21(cell);
	vec2 offset = vec2(hash21(cell + 16.9), hash21(cell - 8.1)) * 0.48 + 0.24;
	float pin = (1.0 - smoothstep(0.03, 0.19, length(fract(stars) - offset)));
	color += vec3(0.72,0.84,1.0) * pin * smoothstep(0.988, 0.9995, st)
		* (1.0 - day) * (1.0 - twilight * 0.75) * smoothstep(0.02, 0.24, altitude);

	if (direction.y > 0.015) {
		vec2 cloud_uv = direction.xz / (altitude + 0.31) * 2.55;
		cloud_uv += vec2(TIME * 0.016, TIME * 0.009);
		float density = clouds(cloud_uv);
		float cover = smoothstep(0.54, 0.71, density) * smoothstep(0.024, 0.13, altitude);
		float sun_edge = clamp(density * 1.3 - clouds(cloud_uv + sun_direction.xz * 0.24), 0.0, 1.0);
		vec3 bottom = mix(vec3(0.12,0.15,0.24), vec3(0.65,0.73,0.83), day);
		vec3 silver = mix(vec3(0.29,0.35,0.46), vec3(0.97,0.98,0.94), day);
		bottom = mix(bottom, vec3(0.76,0.41,0.32), twilight * 0.64);
		silver = mix(silver, vec3(1.0,0.77,0.48), twilight * 0.76);
		color = mix(color, mix(bottom, silver, smoothstep(0.0, 0.52, density - 0.37 + sun_edge)), cover * 0.95);
		float disk = smoothstep(0.9985, 0.99913, sun_angle);
		float corona = pow(sun_angle, 184.0) * 0.35;
		float visible = smoothstep(-0.027, 0.09, sun_direction.y) * (1.0 - cover * 0.75);
		vec3 gold = mix(vec3(1.0,0.96,0.76), vec3(1.0,0.61,0.30), twilight * 0.62);
		color += gold * (disk * 1.13 + corona) * visible;
		vec3 moon = -sun_direction;
		float moon_dot = max(dot(direction, moon), 0.0);
		float moon_face = smoothstep(0.99933, 0.99966, moon_dot);
		color += vec3(0.70,0.81,0.95) * (moon_face + pow(moon_dot,110.0) * 0.11)
			* (1.0 - day) * (1.0 - cover * 0.70) * smoothstep(0.0,0.15,moon.y);
	}
	COLOR = color * mix(1.0, 0.46, encounter_shade);
}
