shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec4 cloth_tint : source_color = vec4(0.68, 0.54, 0.38, 1.0);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float movement = 0.28;

void vertex() {
	VERTEX.z += (sin(UV.y * 7.0 - TIME * 2.7) + 0.36 * sin(UV.x * 12.0 - TIME * 4.1))
		* sin(UV.x * 2.8) * UV.y * movement;
}

void fragment() {
	vec2 weave = texture(grain, UV * vec2(2.1, 2.9)).rg;
	float seams = smoothstep(0.89, 0.99, fract(UV.x * 4.0)) * 0.20;
	ALBEDO = cloth_tint.rgb * (0.78 + 0.36 * weave.r - seams);
	ROUGHNESS = 0.96;
}
