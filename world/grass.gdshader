shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;

uniform vec3 explorer;
varying vec3 tint;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 d = center.xz - CAMERA_POSITION_WORLD.xz;
	float fade = 1.0 - smoothstep(380.0, 1030.0, dot(d, d));
	vec2 offset = center.xz - explorer.xz;
	float bend = max(0.0,1.0 - dot(offset,offset) * 0.87) * step(abs(center.y - explorer.y), 1.15);
	float wind = sin(dot(center.xz,vec2(0.79,0.37)) - TIME * 2.3) + 0.46 * sin(center.z * 1.47 - TIME * 3.02);
	VERTEX.xz += (vec2(0.092,0.036) * wind + offset * bend * 0.75) * UV.y * UV.y * fade;
	VERTEX.y = center.y + (VERTEX.y - center.y) * fade * (1.0 - bend * 0.64);
	NORMAL = vec3(0.0,1.0,0.0);
	tint = COLOR.rgb * mix(vec3(0.45,0.62,0.56),vec3(1.38,1.21,0.94),UV.y);
	if (UV.x < -0.5) { tint = vec3(0.08,0.28,0.025); }
	if (UV.x > 0.5) { tint = COLOR.rgb * 1.05; }
}

void fragment() {
	ALBEDO = tint;
	NORMAL = VIEW_MATRIX[1].xyz;
}
