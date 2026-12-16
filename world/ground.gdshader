shader_type spatial;
uniform float wet = 0.0;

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
	vec3 grass = mix(vec3(0.04,0.19,0.119), vec3(0.388,0.554,0.137), smoothstep(-0.56,0.51,field));
	grass *= 1.0 + 0.31 * detail.r;
	float rim = UV.x + paint.x * 0.58 + paint.y * 0.44 + detail.r * 0.32;
	vec3 earth = mix(vec3(0.353,0.179,0.069),vec3(0.68,0.474,0.223),
		clamp(0.7 + detail.g * 1.15 + paint.y * 0.2 - 0.25 * smoothstep(0.68,1.8,rim),0.0,1.0));
	vec3 base = mix(earth, grass, smoothstep(1.05,2.06,rim));
	vec3 cliff = mix(vec3(0.103,0.134,0.179), vec3(0.454,0.425,0.336), clamp(stone * 1.12 + detail.b * 0.36,0.0,1.0));
	base = mix(cliff, base, smoothstep(0.71,0.82,slope + paint.x * 0.10 + (stone - 0.5) * 0.13));
	base = mix(earth, base, smoothstep(0.22,1.18,world.y + 0.28 * paint.y));
	float forest = smoothstep(124.0,190.0,-p.x) * (1.0-smoothstep(45.0,74.0,p.y));
	base *= mix(vec3(1.0),vec3(0.39,0.69,0.74),forest);
	float beach = smoothstep(207.0,242.0,p.y + field*7.0);
	base = mix(base, vec3(0.84,0.69,0.43) * (0.94+0.22*detail.g), beach * smoothstep(0.63,0.81,slope));
	float ice = 1.0 - smoothstep(15.0,18.0,length(p-vec2(-97.0,-258.0)) + paint.x*1.5);
	float frost = smoothstep(210.0,250.0,-p.y + 13.0 * field);
	vec3 slate = mix(vec3(0.07,0.13,0.23),vec3(0.33,0.42,0.51),stone);
	float snow = smoothstep(0.38,0.79,slope + 0.38 * paint.x + detail.b * 0.2);
	vec3 powder = mix(slate,vec3(0.63,0.78,0.93) * (0.94 + detail.r * 0.1),snow);
	base = mix(base,powder,frost);
	base = mix(base,vec3(0.15,0.49,0.72) + 0.2 * detail.g,ice);
	base *= mix(1.0,0.68,wet);
	ROUGHNESS = mix(0.92,0.19,max(ice,wet*0.73));
	float occlusion = texture(shade, p / 800.0 + 0.5).r;
	ALBEDO = base * mix(vec3(0.36,0.52,0.66),vec3(1.0),occlusion);
}
