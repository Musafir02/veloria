shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 fibers = texture(grain, UV * vec2(0.47, 3.2)).rgb;
	float edge = mix(0.69, 1.0, smoothstep(0.0, 0.14, min(UV.y, 1.0 - UV.y)));
	ALBEDO = COLOR.rgb * edge * (0.74 + fibers.g * 0.45);
	ROUGHNESS = 0.96;
}
