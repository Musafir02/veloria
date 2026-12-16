shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
	VERTEX.z -= UV.y * UV.y * (0.08 + 0.05 * sin(3.7*TIME + 4.2*UV.x + UV.y*2.0));
	VERTEX.x += sin(TIME * 2.7 + UV.y * 2.3) * 0.051 * UV.y;
}
void fragment() {
	ALBEDO = COLOR.rgb;
}
