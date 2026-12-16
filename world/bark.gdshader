shader_type spatial;
render_mode specular_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
void fragment() {
	float v = texture(brush,UV*vec2(0.38,1.3)).b;
	ALBEDO = COLOR.rgb * (0.68 + floor(v*5.0)*0.16);
}
