shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;

uniform vec3 explorer = vec3(0.0,-100.0,0.0);
uniform float sight = 15.0;
varying vec3 tint;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 d = center.xz - CAMERA_POSITION_WORLD.xz;
	float range_sq = dot(d, d);
	float fade = smoothstep(0.8, 6.25, range_sq) * (1.0 - smoothstep(0.48*sight*sight,sight*sight,range_sq));
	vec2 offset = center.xz - explorer.xz;
	float bend = max(0.0,1.0 - dot(offset,offset) * 1.5) * step(abs(center.y - explorer.y), 1.15);
	float swell = sin(dot(center.xz,vec2(0.61,0.34)) - TIME * 1.86);
	float wind = swell + 0.31 * sin(dot(VERTEX.xz,vec2(2.8,1.75)) - TIME * 3.7 + UV.x * 2.0);
	VERTEX.xz += (vec2(0.094,0.048) * (wind + 0.36) + offset * bend * 0.75) * UV.y * UV.y * fade;
	VERTEX.y = center.y + (VERTEX.y - center.y) * fade * (1.0 - bend * 0.43);
	NORMAL = vec3(0.0,1.0,0.0);
	tint = COLOR.rgb * mix(vec3(0.63,0.79,0.63),vec3(1.23,1.17,1.06),UV.y);
	if (UV.x < -0.5) { tint = vec3(0.08,0.28,0.025); }
	tint *= 0.94 + 0.19 * UV.x + 0.056 * swell;
	tint += vec3(0.021,0.028,0.009) * UV.y * UV.y;
	if (UV.x > 0.5) { tint = COLOR.rgb * 1.42; }
	if (UV.x > 1.5) { tint = vec3(1.0,0.57,0.044); }
}

void fragment() {
	ALBEDO = tint;
	NORMAL = VIEW_MATRIX[1].xyz;
}
