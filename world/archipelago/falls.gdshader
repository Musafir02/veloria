shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float drop = UV.y;
	VERTEX.z += 2.5 * drop + 0.42 * sin(6.0 * drop);
	VERTEX.x *= 1.0 - 0.19 * drop + 0.4 * smoothstep(0.74, 1.0, drop);
}

void fragment() {
	vec2 p = UV;
	float drop = p.y * 8.0 - TIME * 2.4;
	float ripple = sin(drop * 3.0 + p.x * 7.0) + sin(drop * 1.3 + p.x * 16.0);
	float edge = abs(p.x - 0.5) + ripple * 0.026;
	// Continuous core, with the cutout confined to the broken edges of the spray.
	if (edge > 0.41 + 0.039 * sin(drop * 5.0) - 0.18 * smoothstep(0.86, 1.0, p.y)) {
		discard;
	}
	float filament = sin(p.x * 38.0 + ripple * 0.41);
	float foam = 0.33 + 0.15 * filament + 0.11 * ripple + 0.32 * smoothstep(0.19, 0.4, edge);
	foam += 0.44 * smoothstep(0.74, 1.0, p.y);
	ALBEDO = mix(vec3(0.115, 0.47, 0.66), vec3(0.85, 0.97, 1.0), clamp(foam, 0.0, 1.0));
}
