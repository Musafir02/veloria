shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 scroll = vec2(UV.x * 2.3, sqrt(UV.y + 0.02) * 0.88 - TIME * 0.62);
	float streaks = texture(brush, scroll).r;
	float spray = texture(brush, scroll * vec2(3.0, 1.5) + vec2(0.0, TIME * 0.14)).g;
	float channels = sin(UV.x * 43.0) * 0.11 + cos(UV.x * 19.0) * 0.085;
	float white = smoothstep(0.34, 0.74, streaks * 0.76 + spray * 0.28 + channels);
	white = max(white, smoothstep(0.74, 1.0, UV.y + spray * 0.09));
	ALBEDO = mix(vec3(0.055, 0.52, 0.68), vec3(0.68, 0.91, 1.0), white);
}
