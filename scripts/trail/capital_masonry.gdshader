shader_type spatial;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 stone_color : source_color = vec4(0.64,0.55,0.40,1.0);
uniform vec2 block_size = vec2(1.09,0.46);
uniform bool paved = false;
uniform sampler2D wall_paint : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 architectural_point;
varying vec3 orientation;
void vertex(){
	architectural_point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz / vec3(2.05,1.7,2.05);
	orientation = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float stone_hash(vec2 cell){return fract(sin(dot(cell,vec2(49.16,163.47)))*47451.15);}
void fragment(){
	vec3 q=architectural_point;
	vec2 plane = abs(orientation.x) > abs(orientation.z) ? q.zy : q.xy;
	if (paved || abs(orientation.y) > 0.7) plane=q.xz;
	// The texture holds seven courses; block_size.y is the height of one.
	vec2 uv = vec2(plane.x, -plane.y) / (block_size.y * 7.0);
	vec3 painted = texture(wall_paint, uv).rgb;
	float broad = texture(wall_paint, uv * 0.23 + vec2(0.37, 0.11)).g;
	vec3 color = painted * mix(vec3(1.0), stone_color.rgb * 1.6, 0.45) * (0.82 + 0.36 * broad);
	ALBEDO = color;
	float relief = dot(color, vec3(0.299, 0.587, 0.114)) * 0.09;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(relief) * r1 + dFdy(relief) * r2));
	ROUGHNESS=0.92;
	SPECULAR=0.2;
}
