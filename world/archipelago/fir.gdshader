shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec3 local;

void vertex() {
	local = VERTEX;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = smoothstep(0.05, 0.24, length(VERTEX.xz));
	float gust = sin(dot(world.xz, vec2(0.47, 0.28)) - TIME * 1.92);
	VERTEX.xz += vec2(0.008, 0.004) * gust * bend;
	VERTEX.y += 0.005 * gust * bend;
	if (COLOR.g > COLOR.r) {
		NORMAL = normalize(vec3(NORMAL.x * 0.56, 0.71 + NORMAL.y * 0.48, NORMAL.z * 0.56));
		COLOR.rgb *= mix(vec3(0.64, 0.72, 0.77), vec3(1.51, 1.29, 0.86), bend);
	}
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	if (pigment.r > pigment.g) {
		float stripe = sin(551.0 * local.x + 380.0 * local.z + sin(local.y * 18.0));
		pigment *= 1.16 + 0.29 * stripe;
	} else {
		pigment *= vec3(1.28, 1.25, 1.06);
	}
	ALBEDO = pigment;
}
