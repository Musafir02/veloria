shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform bool loose_stone = false;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;
varying vec4 pigment;

void vertex() {
	if (loose_stone) {
		float span = max(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
		float near_lens = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
		float clear = smoothstep(span + 0.32, span + 1.62, near_lens);
		VERTEX *= mix(clear, 1.0, smoothstep(2.6, 3.2, span));
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	pigment = COLOR;
}

void fragment() {
	vec3 n = normalize(facing);
	vec2 face = abs(n.x) > abs(n.z) ? world.zy : world.xy;
	face = mix(face, world.xz, smoothstep(0.68, 0.91, abs(n.y)));
	vec3 cracks = texture(relief, face * 0.145).rgb - 0.5;
	vec3 grain = texture(brush, face * vec2(0.42, 0.65)).rgb;
	vec3 growth = texture(brush, world.xz * 0.15 + world.y * vec2(0.043, 0.11)).rgb;
	float ledges = sin(world.y * 1.12 + world.x * 0.19 - world.z * 0.15 + grain.r * 2.2);
	float moss = smoothstep(0.33, 0.57, growth.r + max(n.y, 0.0) * 0.34 - 0.19 + cracks.b * 0.41);
	moss *= pigment.a * smoothstep(-0.19, 0.54, n.y);
	vec3 rock = pigment.rgb * (0.70 + grain.r * 0.61 + ledges * 0.087 + 1.17 * cracks.b);
	rock *= mix(vec3(0.65, 0.73, 0.87), vec3(1.18, 1.09, 0.95), smoothstep(-0.48, 0.53, n.y));
	NORMAL = mat3(VIEW_MATRIX) * normalize(n + (grain - 0.5 + cracks) * 0.28);
	vec3 green = mix(vec3(0.080, 0.13, 0.041), vec3(0.27, 0.36, 0.056), growth.g);
	ALBEDO = mix(rock, green, moss * 0.94);
	// The baked vine leaves have green vertex pigment and zero moss weight.
	float leaf = step(pigment.a, 0.01) * step(pigment.r * 1.34, pigment.g);
	EMISSION = pigment.rgb * (0.21 * leaf);
	ROUGHNESS = 0.92;
}
