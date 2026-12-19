shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 solar;
uniform float strength;
varying flat vec2 light_uv;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
	vec4 light = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * solar, 0.0);
	light_uv = 0.5 + vec2(0.5,-0.5) * light.xy / max(light.w, 0.01);
}
void fragment() {
	vec2 delta = light_uv - SCREEN_UV;
	float radius = length(delta * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0));
	float envelope = 1.0 - smoothstep(0.09, 0.89, radius);
	float jitter = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	float light = 0.0;
	for (int i = 0; i < 12; i++) {
		float t = (float(i) + jitter) / 12.0;
		vec2 p = SCREEN_UV + delta * t * 0.81;
		vec2 edge = min(p, 1.0 - p);
		float open_sky = 1.0 - step(0.000001, textureLod(scene_depth, p, 0.0).r);
		light += open_sky * smoothstep(0.0, 0.035, min(edge.x, edge.y)) * (1.0 - t * 0.55);
	}
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	float haze = 1.0 - smoothstep(0.005, 0.036, depth);
	ALBEDO = vec3(1.0, 0.81, 0.51) * strength * envelope * light * haze / 12.0;
	ALPHA = 1.0;
}
