shader_type sky;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;

void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 blue = mix(vec3(0.72,0.91,1.0), vec3(0.036,0.346,0.814), smoothstep(0.0,0.55,elevation));
	blue = mix(blue, vec3(0.02,0.14,0.53), smoothstep(0.47,1.0,elevation));
	vec2 p = EYEDIR.xz / (0.27 + elevation) * 0.205;
	float drift = texture(brush, p).r;
	float wisps = texture(brush, p * 3.1).r;
	float field = drift * 0.78 + wisps * 0.22;
	float edge = smoothstep(0.53,0.554, field);
	vec3 cloud = mix(vec3(0.56,0.756,0.96),vec3(1.06,1.05,1.02), smoothstep(0.51,0.68,field + elevation * 0.065));
	vec3 lit = mix(blue,cloud,edge * smoothstep(0.02,0.21,elevation));
	float sun = max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
	COLOR = lit + vec3(1.0,0.85,0.64) * (0.21 * pow(sun,12.0) + 0.75 * smoothstep(0.998,0.9999,sun));
}
