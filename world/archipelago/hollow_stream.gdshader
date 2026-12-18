shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

void fragment() {
	float bands = sin(UV.y * 6.1 + TIME * 5.3 + sin(UV.x * 9.0 + UV.y) * 0.85);
	float streak = sin(UV.x * 24.0 + sin(UV.y * 0.83 + TIME * 2.3));
	float bank = smoothstep(0.30, 0.50, abs(UV.x - 0.5));
	float foam = smoothstep(0.40, 0.94, bands) * (bank * 0.36 + 0.12 * max(streak, 0.0));
	ALBEDO = mix(vec3(0.009, 0.125, 0.137), vec3(0.38, 0.70, 0.63), foam);
	EMISSION = vec3(0.007, 0.034, 0.031);
	NORMAL = normalize(NORMAL + vec3(streak, bands, 0.0) * 0.12);
	ROUGHNESS = 0.31;
	SPECULAR = 0.32;
}
