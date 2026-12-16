shader_type spatial;
render_mode specular_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
void vertex() {
	vec3 pivot = MODEL_MATRIX[3].xyz;
	float phase = dot(pivot.xz,vec2(0.64,0.21));
	float weight = smoothstep(0.25,1.0,1.0-UV.y);
	float flex = sin(TIME*1.6+phase)*0.016+sin(TIME*2.9+phase*0.59)*0.008;
	VERTEX.x += weight*flex;
}
void fragment() {
	float v = texture(brush,UV*vec2(0.38,1.3)).b;
	ALBEDO = COLOR.rgb * (0.68 + floor(v*5.0)*0.16);
}
