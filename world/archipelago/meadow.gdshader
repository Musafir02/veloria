shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;

uniform sampler2D cards : filter_linear_mipmap, repeat_disable;
uniform float start;
uniform float reach;
uniform bool outer;
varying vec3 leaf_normal;
varying vec3 blossom;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float dist = length(root - CAMERA_POSITION_WORLD);
	float stagger = fract(dot(root.xz, vec2(0.751, 0.427))) * 0.11;
	float fade = smoothstep(start * (0.54 + stagger), start * (0.88 + stagger), dist)
		* (1.0 - smoothstep(reach * (0.65 + stagger), reach, dist));
	float kind = floor(COLOR.a * 3.0 + 0.5);
	vec3 up = MODEL_MATRIX[1].xyz;
	leaf_normal = normalize(up);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	right.y = -dot(right.xz, leaf_normal.xz) / leaf_normal.y;
	float rise = 1.0 - UV.y;
	float turn = outer ? 0.0 : sin(dot(root.xz, vec2(0.56, 0.39)) - TIME * 1.95);
	float gust = (0.3 + turn) * rise * rise * (outer ? 0.016 : 0.054);
	float scale = fade * (0.95 + 0.05 * turn);
	VERTEX = root + (right * (UV.x - 0.5) * MODEL_MATRIX[0].x + up * (rise - 0.09)) * scale;
	VERTEX.xz += vec2(1.0, 0.6) * gust * scale;
	UV = (vec2(mod(kind, 2.0), floor(kind * 0.5)) + UV * 0.96 + 0.02) * 0.5;
	blossom = kind == 2.0 ? vec3(0.61, 0.34, 0.87) : mix(vec3(1.0, 0.68, 0.055), vec3(1.0, 0.966, 0.83), step(0.18, fract(dot(root.xz, vec2(0.017, 0.025)))));
}

void fragment() {
	vec3 ink = texture(cards, UV).rgb;
	if (ink.b < 0.42) {
		discard;
	}
	vec3 grass = COLOR.rgb * (0.23 + ink.r * 1.12);
	ALBEDO = mix(grass, blossom, smoothstep(0.12, 0.72, ink.g));
	NORMAL = mat3(VIEW_MATRIX) * leaf_normal;
}
