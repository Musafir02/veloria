shader_type spatial;
render_mode specular_disabled;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
}

void fragment() {
	vec2 p = pos * vec2(0.85,4.6);
	float wave = sin(p.y + sin(p.x + TIME) * 1.6 + TIME) + cos(p.x * 2.7 - p.y * 0.7 + TIME * 0.6);
	float glint = smoothstep(1.8, 1.98, wave);
	ALBEDO = mix(vec3(0.025,0.34,0.48),vec3(0.075,0.60,0.67),0.5 + 0.22 * wave) + 0.27 * glint;
}
