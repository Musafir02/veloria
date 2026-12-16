shader_type spatial;
render_mode specular_disabled;

varying vec3 world;
varying float slope;

void vertex() {
	world = VERTEX;
	slope = NORMAL.y;
}

void fragment() {
	vec2 p = world.xz;
	float mottle = sin(p.x * 2.8 + sin(p.y * 3.6)) * cos(p.y * 4.1 + p.x);
	float patch = UV.y + 0.09 * mottle + 0.15 * sin(p.y + sin(p.x));
	vec3 grass = mix(vec3(0.079,0.29,0.088), vec3(0.52,0.68,0.104), smoothstep(-0.7,0.76,patch));
	vec3 soil = mix(vec3(0.53,0.32,0.13), vec3(0.95,0.73,0.36), 0.55 + patch * 0.27 + mottle * 0.08);
	vec3 base = mix(soil, grass, smoothstep(1.1,2.15, UV.x + patch * 0.42));
	base = mix(vec3(0.22,0.24,0.235) + patch * 0.08, base, smoothstep(0.68,0.89,slope));
	ALBEDO = mix(soil, base, smoothstep(0.18,1.15,world.y + 0.18 * patch));
}
