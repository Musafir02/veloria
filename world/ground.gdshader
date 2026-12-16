shader_type spatial;
render_mode specular_disabled;

uniform sampler2D terrain : repeat_enable, filter_linear_mipmap;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D shade : repeat_disable, filter_linear;
varying vec3 world;
varying float slope;

void vertex() {
	world = VERTEX;
	slope = NORMAL.y;
}

void fragment() {
	vec2 p = world.xz;
	vec2 paint = texture(brush, p * 0.026).rg - 0.5;
	vec3 detail = texture(terrain, p * 0.147 + paint * 0.046).rgb - 0.5;
	vec2 cliff_uv = vec2(p.x * 0.069 + p.y * 0.049,world.y * 0.062 + p.y * 0.014);
	float stone = texture(terrain, cliff_uv + paint * 0.072).b;
	float field = UV.y * 0.64 + paint.x * 1.36 + paint.y * 0.33 + detail.r * 0.36;
	vec3 grass = mix(vec3(0.029,0.233,0.098), vec3(0.44,0.667,0.076), smoothstep(-0.56,0.51,field));
	grass *= 1.0 + 0.31 * detail.r;
	float rim = UV.x + paint.x * 0.58 + paint.y * 0.44 + detail.r * 0.32;
	vec3 earth = mix(vec3(0.353,0.179,0.069),vec3(0.92,0.672,0.332),
		clamp(0.7 + detail.g * 1.15 + paint.y * 0.2 - 0.25 * smoothstep(0.68,1.8,rim),0.0,1.0));
	vec3 base = mix(earth, grass, smoothstep(1.32,1.90,rim));
	vec3 cliff = mix(vec3(0.103,0.134,0.179), vec3(0.454,0.425,0.336), clamp(stone * 1.12 + detail.b * 0.36,0.0,1.0));
	base = mix(cliff, base, smoothstep(0.71,0.82,slope + paint.x * 0.10 + (stone - 0.5) * 0.13));
	base = mix(earth, base, smoothstep(0.22,1.18,world.y + 0.28 * paint.y));
	float occlusion = texture(shade, p / 500.0 + 0.5).r;
	ALBEDO = base * mix(vec3(0.36,0.52,0.66),vec3(1.0),occlusion);
}
