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
	vec3 grass = mix(vec3(0.052,0.322,0.161), vec3(0.393,0.765,0.104), smoothstep(-0.56,0.51,field));
	grass *= 1.0 + 0.18 * detail.r;
	float rim = UV.x + paint.x * 0.58 + paint.y * 0.44 + detail.r * 0.32;
	vec3 earth = mix(vec3(0.44,0.29,0.132),vec3(0.79,0.622,0.291),
		clamp(0.7 + detail.g * 0.69 + paint.y * 0.2 - 0.25 * smoothstep(0.68,1.8,rim),0.0,1.0));
	float fleck = smoothstep(0.07,0.10,detail.g + paint.y * 0.22);
	float track = smoothstep(0.14,0.37,abs(rim - 0.79));
	earth *= 1.13 - track * 0.12 + fleck * 0.065;
	grass *= mix(vec3(0.71,0.78,0.54),vec3(1.0),smoothstep(1.5,2.7,rim));
	vec3 base = mix(earth, grass, smoothstep(0.91,1.56,rim + 0.19 * fleck));
	vec3 cliff = mix(vec3(0.103,0.134,0.179), vec3(0.454,0.425,0.336), clamp(stone * 1.12 + detail.b * 0.36,0.0,1.0));
	base = mix(cliff, base, smoothstep(0.66,0.76,slope + paint.x * 0.10 + (stone - 0.5) * 0.13));
	float bank = 1.0 - smoothstep(0.54,1.34,world.y + 0.52 * paint.y + detail.g * 0.18);
	vec3 sand = mix(vec3(0.47,0.44,0.23),vec3(0.91,0.78,0.48),smoothstep(-0.35,0.33,world.y));
	base = mix(base,sand * (1.0 + 0.12 * detail.g + 0.09 * paint.r),bank);
	float forest = smoothstep(124.0,190.0,-p.x) * (1.0-smoothstep(45.0,74.0,p.y));
	base *= mix(vec3(1.0),vec3(0.39,0.69,0.74),forest);
	float beach = smoothstep(207.0,242.0,p.y + field*7.0);
	base = mix(base, vec3(0.84,0.69,0.43) * (0.94+0.22*detail.g), beach * smoothstep(0.63,0.81,slope));
	float ice = 1.0 - smoothstep(15.0,18.0,length(p-vec2(-97.0,-258.0)) + paint.x*1.5);
	float frost = smoothstep(210.0,250.0,-p.y + 13.0 * field);
	vec3 slate = mix(vec3(0.024,0.058,0.14),vec3(0.20,0.30,0.47),stone);
	float snow = smoothstep(0.59,0.72,slope + 0.31 * paint.x + detail.b * 0.18 + (world.y-90.0)*0.003);
	vec3 powder = mix(slate,vec3(0.63,0.78,0.93) * (0.94 + detail.r * 0.1),snow);
	base = mix(base,powder,frost);
	base = mix(base,vec3(0.15,0.49,0.72) + 0.2 * detail.g,ice);
	base *= mix(1.0,0.68,wet);
	ROUGHNESS = mix(0.92,0.19,max(ice,wet*0.73));
	float occlusion = texture(shade, p / 800.0 + 0.5).r;
	float clouds = texture(brush,p * 0.0047 + vec2(0.0021,-0.0008) * TIME).r;
	base *= mix(vec3(0.69,0.83,0.94),vec3(1.08,1.04,1.0),smoothstep(0.36,0.53,clouds));
	base *= mix(vec3(0.42,0.62,0.81),vec3(1.13,1.09,1.04),COLOR.r);
	ALBEDO = base * mix(vec3(0.36,0.52,0.66),vec3(1.0),occlusion);
}
