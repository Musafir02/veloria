shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 cliff_axis = normalize(vec2(world_normal.z, -world_normal.x) + vec2(0.01, 0.01));
	vec2 surface = vec2(dot(world_position.xz, cliff_axis), world_position.y);
	vec2 uv = mix(surface, world_position.xz, smoothstep(0.42, 0.91, world_normal.y));
	float stone = texture(detail, uv * vec2(0.39, 0.19)).b;
	float layer = sin(world_position.y * 0.79 + dot(world_position.xz, vec2(0.29, 0.13)) + stone * 2.1);
	vec3 cut = texture(relief, uv * vec2(0.043, 0.021)).rgb - 0.5;
	vec3 strata = COLOR.rgb * (0.67 + stone * 0.54 + layer * 0.18 + cut.b * 1.38);
	float moss = smoothstep(0.25, 0.72, world_normal.y + cut.r * 0.62);
	ALBEDO = mix(strata, vec3(0.16, 0.28, 0.067) * (0.78 + stone * 0.55), moss * 0.81);
	NORMAL = mat3(VIEW_MATRIX) * normalize(world_normal + cut * 0.53);
	ROUGHNESS = 0.94;
}
