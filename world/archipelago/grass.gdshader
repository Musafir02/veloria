shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;

uniform vec3 explorer;
uniform float sight = 24.0;
varying vec3 pigment;
varying vec3 light_normal;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 d = root - CAMERA_POSITION_WORLD;
	float distance_sq = dot(d, d);
	float stagger = 0.14 * fract(dot(root.xz, vec2(0.723, 0.571)));
	float reach = 1.0 - smoothstep((0.49 + stagger) * sight * sight, sight * sight, distance_sq);
	float rise = clamp(UV.y, 0.0, 1.0);
	vec2 offset = root.xz - explorer.xz;
	float bend = max(0.0, 1.0 - dot(offset, offset) * 1.7) * step(abs(root.y - explorer.y), 1.15);
	float gust = sin(dot(root.xz, vec2(0.56, 0.39)) - TIME * 1.95);
	float breeze = gust + 0.38 * sin(dot(root.xz, vec2(2.9, 1.95)) - TIME * 3.7);
	float clearance = clamp((CAMERA_POSITION_WORLD.y - root.y - 0.10) * 0.92, 0.08, 1.0);
	float lens = mix(clearance, 1.0, smoothstep(1.0, 8.0, dot(d.xz,d.xz)));
	float stiffness = UV.x > 2.5 ? 0.32 : 1.0;
	float lift = reach * lens * (1.0 - bend * 0.54 * stiffness);
	VERTEX = root + (VERTEX - root) * vec3(reach,lift,reach);
	VERTEX.xz += (vec2(0.073, 0.043) * (breeze + 0.3) + offset * bend * 0.66) * rise * rise * lift * stiffness;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 outward = VERTEX - root;
	light_normal = normalize(axis + vec3(outward.x, 0.0, outward.z) * 0.54);
	float tip = smoothstep(0.24, 0.98, rise);
	pigment = COLOR.rgb * mix(vec3(0.147, 0.278, 0.31), vec3(1.24, 1.32, 0.98), tip);
	pigment *= 0.72 + 1.17 * UV.x + 0.081 * gust;
	pigment += vec3(0.031, 0.03, 0.006) * tip;
	float sweep = sin(dot(root.xz, vec2(0.61, -1.41)) + gust * 0.52 + sin(root.z * 0.74));
	pigment *= mix(vec3(0.66,0.80,0.97),vec3(1.14,1.12,0.99),smoothstep(-0.78,0.62,sweep));
	if (UV.x < -0.5) {
		pigment = mix(vec3(0.016,0.055,0.011),vec3(0.12,0.26,0.023), rise);
	} else if (UV.x > 2.5) {
		float sun = smoothstep(0.32, 1.04, rise + dot(outward.xz,vec2(0.37,0.13)));
		pigment = COLOR.rgb * mix(vec3(0.018,0.085,0.057), vec3(0.37,0.50,0.071), sun);
		light_normal = normalize(axis + vec3(outward.x, 0.0, outward.z) * 1.35);
	} else if (UV.x > 1.5) {
		pigment = vec3(0.98, 0.37, 0.012);
	} else if (UV.x > 0.5) {
		pigment = COLOR.rgb * 0.94;
	}
}

void fragment() {
	ALBEDO = pigment;
	NORMAL = mat3(VIEW_MATRIX) * normalize(light_normal);
}
