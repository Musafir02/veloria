shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 tint;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	float fade = 1.0 - smoothstep(24.0, 41.0, distance(p.xz, CAMERA_POSITION_WORLD.xz));
	float wind = sin(p.x * 0.72 + p.z * 0.45 + TIME * 2.2) + 0.4 * cos(p.z * 1.78 + TIME * 3.4);
	VERTEX.x += 0.14 * wind * UV.y;
	VERTEX.y *= fade;
	NORMAL = vec3(0.0, 1.0, 0.0);
	tint = COLOR.rgb * mix(0.52, 1.26, UV.y);
}

void fragment() {
	ALBEDO = tint;
	NORMAL = normalize(VIEW_MATRIX[1].xyz);
}
