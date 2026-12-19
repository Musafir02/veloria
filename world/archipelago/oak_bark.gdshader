shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying float elevation;

void vertex() {
	elevation = VERTEX.y;
}

void fragment() {
	vec2 uv = UV * vec2(4.0, 1.35);
	vec2 grain = texture(brush, uv * vec2(0.25, 0.64)).rg;
	vec3 fibres = texture(brush, uv + 0.16 * grain).rgb;
	float line = fibres.g;
	float groove = smoothstep(0.15, 0.85, line + 0.45 * grain.r - 0.23);
	vec3 bark = mix(vec3(0.042,0.019,0.016), vec3(0.25,0.138,0.072), groove);
	float furrow = smoothstep(0.29, 0.54, fibres.r * 0.72 + grain.r * 0.28);
	bark *= mix(vec3(0.58,0.63,0.74), vec3(1.12,1.07,1.0), furrow);
	float moss = (1.0 - smoothstep(0.025,0.28,elevation)) * smoothstep(0.47,0.79,grain.g * 0.68 + fibres.b * 0.32);
	ALBEDO = mix(bark, vec3(0.09,0.127,0.036) * (0.65 + groove), moss) * mix(COLOR.rgb,vec3(1.0),0.28);
}
