shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;

uniform vec3 explorer;
uniform float sight = 24.0;
varying vec3 pigment;
varying vec3 light_normal;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 d = root.xz - CAMERA_POSITION_WORLD.xz;
	float distance_sq = dot(d, d);
	float range = 1.0 - smoothstep(0.45 * sight * sight, sight * sight, distance_sq);
	float rise = UV.y;
	vec2 offset = root.xz - explorer.xz;
	float bend = max(0.0, 1.0 - dot(offset, offset) * 1.7) * step(abs(root.y - explorer.y), 1.15);
	float gust = sin(dot(root.xz, vec2(0.56, 0.39)) - TIME * 1.95);
	float breeze = gust + 0.38 * sin(dot(root.xz, vec2(2.9, 1.95)) - TIME * 3.7 + UV.x * 3.0);
	// Only fold plants immediately touching the lens. Keep the near slope covered.
	float clearance = clamp((CAMERA_POSITION_WORLD.y - root.y - 0.10) * 0.92, 0.08, 1.0);
	float lens = mix(clearance, 1.0, smoothstep(1.0, 9.0, distance_sq));
	float lift = range * smoothstep(0.05, 0.38, distance_sq) * lens * (1.0 - bend * 0.46);
	VERTEX.y = root.y + (VERTEX.y - root.y) * lift;
	VERTEX.xz += (vec2(0.083, 0.052) * (breeze + 0.6) + offset * bend * 0.66) * rise * rise * lift;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	light_normal = normalize(axis + vec3(VERTEX.x - root.x, 0.0, VERTEX.z - root.z) * 0.62);
	float tip = rise * rise;
	pigment = COLOR.rgb * mix(vec3(0.24, 0.38, 0.32), vec3(1.26, 1.42, 1.04), rise);
	pigment *= 0.76 + 0.87 * UV.x + 0.092 * gust;
	pigment += vec3(0.047, 0.048, 0.014) * tip;
	if (UV.x < -0.5) { pigment = vec3(0.067, 0.19, 0.019); }
	if (UV.x > 0.5) { pigment = COLOR.rgb * 1.45; }
	if (UV.x > 1.5) { pigment = vec3(1.0, 0.54, 0.023); }
}

void fragment() {
	ALBEDO = pigment;
	NORMAL = mat3(VIEW_MATRIX) * normalize(light_normal);
}
