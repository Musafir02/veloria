shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform bool mature = false;
varying vec3 world;
varying float lift;
void vertex() {
	lift = VERTEX.y;
	vec2 seed = sin(MODEL_MATRIX[3].xz * vec2(1.56, 0.69));
	VERTEX.xz += lift * (0.027 * seed + 0.042 * (1.0 - lift) * seed.yx);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.g > COLOR.r) {
		lift += mature ? 0.105 + 0.14 * VERTEX.x : 0.021;
		VERTEX.xz += vec2(0.004, 0.002) * sin(dot(world.xz,vec2(0.47,0.28)) - TIME * 1.92);
		NORMAL = normalize(vec3(NORMAL.x * 0.46, 0.87 + NORMAL.y * 0.31, NORMAL.z * 0.46));
	}
}
void fragment() {
	vec3 pigment = COLOR.rgb;
	if (pigment.g > pigment.r) {
		vec2 stroke = texture(brush, world.xz * 0.22 + world.y * vec2(0.13, 0.25)).rg;
		float value = smoothstep(0.51, 0.93, lift + (stroke.r - 0.5) * 0.57);
		vec3 green = mix(vec3(0.022,0.082,0.065),vec3(0.40,0.56,0.087),value);
		pigment = green * (0.25 + stroke.g * 0.68 + pigment.g * 1.18);
	}
	ALBEDO = pigment;
}
