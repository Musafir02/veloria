shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D atlas : filter_linear_mipmap;
varying vec4 foliage;
varying flat float cutoff;

void vertex() {
	cutoff = mix(0.41, 0.24, smoothstep(24.0, 64.0, -MODELVIEW_MATRIX[3].z));
	vec2 pos = MODEL_MATRIX[3].xz;
	float wind = sin(dot(pos,vec2(0.47,0.28)) + UV2.x * 0.27 - TIME * 1.92);
	float flutter = sin(dot(pos,vec2(2.65,0.95)) + UV2.x - TIME * 3.71);
	float tip = UV2.y;
	VERTEX.xz += vec2(0.009,0.004) * tip * (wind + 0.23 * flutter);
	VERTEX.y += tip * 0.0036 * flutter;
	foliage = COLOR;
}

void fragment() {
	vec4 mask = texture(atlas,UV);
	ALPHA = mask.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ALBEDO = foliage.rgb * (0.47 + 0.89 * mask.r + 0.15 * (1.0 - UV.y));
	BACKLIGHT = vec3(0.33,0.25,0.046) * (mask.b * foliage.a);
}
