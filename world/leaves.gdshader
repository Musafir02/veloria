shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform bool fringe = false;
varying vec3 color;
varying vec2 coords;

void vertex() {
	float breeze = sin(VERTEX.x * 0.63 + VERTEX.z * 0.38 - 2.3 * TIME);
	float limb = sin(dot(MODEL_MATRIX[3].xz,vec2(0.71,0.29)) + TIME*1.41);
	VERTEX.y += 0.061 * limb;
	breeze += 0.6 * limb + 0.22 * sin(TIME * 4.9 + VERTEX.z * 5.8);
	VERTEX.xz += vec2(0.12,0.05) * breeze * (fringe ? 1.0 : 0.48);
	coords = vec2(VERTEX.x + VERTEX.z * 0.57, VERTEX.y - VERTEX.z * 0.41) * 0.26;
	float top = smoothstep(-0.65,0.92,dot(NORMAL,vec3(0.61,0.68,0.38)));
	NORMAL = normalize(NORMAL * 0.42 + vec3(0.0,0.85,0.0));
	color = COLOR.rgb * mix(vec3(0.18,0.42,0.65),vec3(1.43,1.28,1.05),top);
}

void fragment() {
	if (-VERTEX.z < 4.5) {
		discard;
	}
	vec2 value = texture(brush,coords).rg;
	float lighting = 0.47 + 0.36 * value.r + 0.17 * floor(value.g * 4.9);
	if (fringe) {
		vec4 leaf = texture(leaves,UV);
		if (leaf.a < 0.46) { discard; }
		lighting *= 0.45 + 0.83 * leaf.r;
	}
	ALBEDO = color * lighting;
}
