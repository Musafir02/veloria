shader_type spatial;
render_mode specular_disabled, world_vertex_coords;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying float top;
void vertex() {
	p = VERTEX;
	top = NORMAL.y;
}
void fragment() {
	vec2 uv = vec2(p.x+p.z*0.47,p.y+p.x*0.13);
	float paint = texture(brush,uv*0.084).r;
	float stone = texture(terrain,uv*0.14 + 0.042*paint).b;
	float moss = smoothstep(0.43,0.84,top + paint * 0.54 - stone * 0.3);
	vec3 rock = mix(COLOR.rgb, vec3(0.17,0.35,0.089), moss*0.74);
	ALBEDO = rock * (0.31 + 0.69*stone + 0.47*paint);
}
