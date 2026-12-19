shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D heightfield : filter_linear, repeat_disable;
uniform bool freshwater = false;
uniform vec2 swimmer = vec2(-10000.0);
uniform vec2 splash_center = vec2(-10000.0);
uniform float splash_age = 99.0;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	vec2 coord = (p / 4000.0 * 512.0 + vec2(0.5)) / 513.0;
	float ground = texture(heightfield, coord).r;
	float depth = world_position.y - ground;
	if (freshwater && depth < -0.1) {
		discard;
	}
	float pulse = sin(p.x * 0.62 + p.y * 0.21 - TIME * 1.4);
	float cross_wave = sin(p.y * 0.87 - p.x * 0.18 + TIME * 0.58);
	float shallows = smoothstep(0.0, freshwater ? 13.0 : 8.2, depth);
	vec3 teal = freshwater ? vec3(0.048, 0.43, 0.34) : vec3(0.021, 0.54, 0.56);
	vec3 blue = freshwater ? vec3(0.017, 0.16, 0.19) : vec3(0.009, 0.127, 0.29);
	vec3 color = mix(teal, blue, shallows) * (0.94 + 0.046 * (pulse + cross_wave));
	float foam = 1.0 - smoothstep(0.22, 1.24, max(depth, 0.0) + 0.38 * pulse);
	float streak = texture(heightfield, coord + vec2(0.0004, 0.0003)).r - ground;
	color = mix(color, vec3(0.40, 0.35, 0.23) * (0.92 + 0.08 * clamp(streak, -1.0, 1.0)), 0.56 * (1.0 - smoothstep(0.1, 3.65, depth)));
	if (!freshwater) {
		float glints = smoothstep(1.72, 1.99, sin(p.x * 2.4 - TIME + pulse * 2.91 + cross_wave) + cos(p.y * 6.72 + cross_wave * 3.15 + pulse * 2.7));
		color += vec3(0.21, 0.29, 0.31) * glints * (0.4 + 0.6 * shallows);
		float breaker = abs(depth - 0.98 + 0.31 * pulse + 0.17 * cross_wave);
		foam += (1.0 - smoothstep(0.02, 0.16, breaker)) * 0.63;
	}
	float wake_distance = distance(p, swimmer);
	float wake = (0.5 + 0.5 * sin(wake_distance * 12.0 - TIME * 8.0)) * (1.0 - smoothstep(0.45, 2.4, wake_distance));
	float ring = 1.0 - smoothstep(0.05, 0.29, abs(distance(p, splash_center) - splash_age * 2.35));
	ring *= (1.0 - smoothstep(0.28, 1.35, splash_age));
	ALBEDO = mix(color, vec3(0.62, 0.85, 0.77), clamp(foam * 0.69 + wake * 0.18 + ring * 0.52, 0.0, 1.0));
	NORMAL = normalize(NORMAL + vec3(pulse, cross_wave, 0.0) * 0.065);
	ROUGHNESS = 0.37;
	SPECULAR = 0.48;
}
