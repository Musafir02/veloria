shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool mist;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	float r = length(UV - 0.5);
	ALBEDO = vec3(0.78, 0.97, 1.0);
	ALPHA = mist ? 0.36 * (1.0 - smoothstep(0.0, 0.5, r)) : 0.92 * (1.0 - smoothstep(0.26, 0.48, r));
}
