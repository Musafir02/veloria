shader_type spatial;
render_mode specular_schlick_ggx;

varying float height;
varying float plane;
void vertex() {
	height = clamp(VERTEX.y, 0.0, 1.0);
	plane = dot(NORMAL, vec3(-0.57, 0.53, 0.62));
}

void fragment() {
	float edge = clamp(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float frost = smoothstep(0.70, 0.99, height);
	float core = 1.0 - smoothstep(0.04, 0.68, height);
	float gleam = pow(edge, 3.0) + 0.57 * frost + core * 0.58;
	vec3 blue = mix(vec3(0.012, 0.12, 0.19), COLOR.rgb, 0.24 + 0.22 * plane);
	ALBEDO = blue * 0.39;
	EMISSION = blue * 0.74 + vec3(0.14, 0.88, 0.94) * gleam;
	ROUGHNESS = 0.22;
}
