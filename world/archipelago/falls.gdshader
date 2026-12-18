shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float drop = UV.y;
	// Begin inside the moss lip, then pour over the outside of the shelf.
	VERTEX.z += 6.8 * (1.0 - exp(-drop * 22.0)) + 2.6 * drop;
	VERTEX.x *= 1.0 - 0.24 * drop + 0.54 * smoothstep(0.63, 1.0, drop);
}

void fragment() {
	float drop = UV.y * 8.0 - TIME * 2.4;
	float ripple = sin(drop * 3.0 + UV.x * 7.0) + sin(drop * 1.3 + UV.x * 16.0);
	float x = UV.x + ripple * 0.013;
	float edge = abs(x - 0.5);
	float strand = sin(x * 56.0 + ripple * 0.35) * 0.5 + 0.5;
	float foam = 0.28 + 0.34 * strand + 0.105 * ripple + 0.29 * smoothstep(0.19, 0.4, edge);
	foam += 0.42 * smoothstep(0.63, 1.0, UV.y);
	ALBEDO = mix(vec3(0.105, 0.47, 0.75), vec3(0.87, 0.96, 1.0), clamp(foam, 0.0, 1.0));
	float mist = smoothstep(0.59 + strand * 0.12, 1.0, UV.y);
	ALPHA = (1.0 - smoothstep(0.28, 0.5, edge + 0.05 * ripple)) * (1.0 - mist) * 0.94;
}
