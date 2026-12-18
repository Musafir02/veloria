shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 drift = vec2(TIME * 0.0012, TIME * 0.0007);
	vec2 p = UV * vec2(2.75, 2.3) + drift;
	vec3 swell = texture(brush, p).rgb;
	vec3 billows = texture(brush, p * 3.1 + swell.rg * 0.2 - drift).rgb;
	float veil = swell.r + 0.48 * billows.r + 0.21 * texture(brush, p * 8.1).r;
	float rim = 1.0 - smoothstep(0.24, 0.5, length(UV - 0.5));
	float bank = smoothstep(0.65, 0.94, veil) * rim;
	ALBEDO = mix(vec3(0.39, 0.57, 0.79), vec3(0.99, 0.97, 0.9), smoothstep(0.74, 1.0, veil));
	ALPHA = 0.89 * bank * smoothstep(0.0, 22.0, abs(CAMERA_POSITION_WORLD.y - NODE_POSITION_WORLD.y));
}
