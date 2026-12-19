shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Linear data at three scales. All UVs are world anchored across the streamed seams.
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_mask : filter_linear, repeat_disable;
uniform sampler2D meadow : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;
varying vec3 world_position;
varying vec3 ground_normal;
varying float thaw;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_normal = NORMAL;
	// Wind-scoured pockets below the permanent snowline.
	vec2 p = world_position.xz;
	thaw = (sin(dot(p, vec2(0.34, 0.18))) + cos(dot(p, vec2(-0.1, 0.53)))) * 0.5;
}

void fragment() {
	vec2 p = world_position.xz;
	vec3 n = normalize(ground_normal);
	vec3 field = texture(detail, p * 0.009).rgb - 0.5;
	vec3 clumps = texture(detail, p * 0.073 + field.rg * 0.045).rgb - 0.5;
	vec3 grain = texture(relief, p / 6.0 + clumps.rg * 0.012).rgb - 0.5;
	float patch = field.r * 0.63 + clumps.g * 0.64 + clumps.r * 0.29;
	float turf = smoothstep(0.025, 0.11, COLOR.g - COLOR.b) * smoothstep(-0.035, 0.043, COLOR.g - COLOR.r);
	float snow = smoothstep(0.38, 0.68, COLOR.b);
	float cliff = 1.0 - smoothstep(0.59, 0.925, n.y + patch * 0.32 + 0.10 * grain.g);
	float stone = max(cliff, snow * smoothstep(0.18, 0.42, patch + 1.22 * (1.0 - n.y)));
	vec3 bed = texture(relief, (p + vec2(0.53, 1.21) * world_position.y) * 0.083).rgb - 0.5;
	vec3 rock = mix(vec3(0.091, 0.125, 0.166), vec3(0.286, 0.254, 0.22), 0.47 + field.g);
	float strata = world_position.y * 0.71 + dot(p, vec2(0.087, -0.037)) + bed.r * 1.28 + clumps.g * 2.9 + field.g * 3.0;
	float ledge = smoothstep(0.03, 0.16, fract(strata)) * (1.0 - smoothstep(0.83, 1.0, fract(strata)));
	rock *= mix(vec3(0.71, 0.76, 0.88), vec3(1.11, 1.06, 0.99), ledge);
	float seam = abs(fract(dot(p, vec2(0.24,-0.18)) + 0.23 * bed.g + 0.19 * field.r + floor(strata) * 0.31) - 0.5);
	float fracture = 1.0 - smoothstep(0.005,0.039,seam);
	float moss = smoothstep(0.51,0.84,n.y + patch * 0.46 + bed.r * 0.27);
	rock = mix(rock,vec3(0.134,0.181,0.057),moss * 0.49);
	rock *= 1.0 - 0.29 * fracture + bed.b * 1.4 + grain.b * 0.53 + clumps.r * 0.29;

	// Cool hollows, sun-bleached ridges, and a dark root layer under nearby blades.
	vec3 sod = COLOR.rgb * mix(vec3(0.47, 0.70, 0.86), vec3(1.24, 1.22, 0.83), smoothstep(-0.34, 0.39, patch));
	sod += vec3(0.085, 0.068, 0.015) * smoothstep(0.01, 0.35, patch);
	sod *= 1.0 + 0.87 * grain.r + 0.39 * clumps.b;
	float root_layer = 1.0 - smoothstep(2.0, 17.0, length(p - CAMERA_POSITION_WORLD.xz));
	sod *= mix(vec3(1.0), vec3(0.53, 0.64, 0.58), root_layer);
	vec3 paint = texture(meadow, p * (1.0 / 52.0) + field.rg * 0.063).rgb;
	float drift = smoothstep(-0.25, 0.18, clumps.b + field.g + 0.22 * grain.r);
	float meadow_fade = smoothstep(8.0, 27.0, length(world_position - CAMERA_POSITION_WORLD)) * smoothstep(0.80, 0.94, n.y);
	vec3 grasses = sod * mix(vec3(0.53,0.75,0.74), vec3(1.06,1.14,0.72), drift) * (0.64 + 0.78 * paint.r);
	grasses += vec3(0.96,0.9,0.73) * paint.g + vec3(1.0,0.63,0.03) * paint.b;
	sod = mix(sod, grasses, meadow_fade);
	vec3 base = mix(COLOR.rgb * (0.93 + grain.g * 0.32 + patch * 0.34), sod, turf);
	base = mix(base, vec3(0.54, 0.63, 0.72) * (0.86 + 0.34 * patch + 0.26 * grain.g), snow);
	float heather = snow * (1.0 - smoothstep(580.0, 609.0, world_position.y))
		* smoothstep(0.31, 0.75, thaw + patch * 0.92);
	base = mix(base, vec3(0.166, 0.157, 0.081) * (0.94 + grain.r + clumps.r), heather);
	float headland = 1.0 - smoothstep(0.55, 1.0, length((p - vec2(2122.0, 2521.0)) * vec2(0.088, 0.042)));
	base = mix(base, vec3(0.21, 0.31, 0.057) * (0.92 + patch + grain.r), headland * smoothstep(0.76, 0.95, n.y));
	float strand = length((p - vec2(3548.83, 3171.88)) * vec2(0.057, 0.040));
	float sand = 1.0 - smoothstep(0.78, 1.36, strand + patch * 0.46);
	vec3 shingle = vec3(0.46, 0.342, 0.191) * (0.94 + grain.g * 0.72 + clumps.r * 0.41);
	float beach = (1.0 - smoothstep(1.3, 4.4, world_position.y + patch * 2.8)) * step(0.0, world_position.y);
	base = mix(base, shingle * vec3(1.24, 1.27, 1.31), max(sand, beach));
	base = mix(base, rock, stone);

	float trail = texture(trail_mask, (p * 0.512 + vec2(0.5)) / 2049.0).r;
	float path = smoothstep(0.33, 0.84, trail + clumps.g * 0.33 + grain.r * 0.32) * (1.0 - cliff);
	vec3 soil = mix(vec3(0.204, 0.118, 0.069), vec3(0.49, 0.314, 0.183), 0.56 + patch);
	soil = mix(soil, vec3(0.36, 0.306, 0.228), smoothstep(0.11, 0.31, grain.g));
	base = mix(base, soil * (0.96 + 0.52 * grain.g + clumps.b * 0.33), path);
	// Small shading variations only, leaving the collision surface unchanged.
	vec2 brush = mix(grain.rb, grain.gb, max(snow, path)) + 0.62 * clumps.gb;
	vec3 micro = vec3(brush.x, stone * (0.31 * ledge - 0.21 * fracture), brush.y) * mix(0.33, 0.59, stone);
	NORMAL = mat3(VIEW_MATRIX) * normalize(n + micro);
	// The roof blocks skylight on the uphill floor inside Crystal Hollow.
	vec2 cave = p - vec2(580.08, 1080.08);
	float shelter = (1.0 - smoothstep(3.9, 5.6, abs(cave.x))) *
		smoothstep(-23.0, -18.0, cave.y) * (1.0 - smoothstep(7.0, 11.5, cave.y));
	base = mix(base, vec3(0.022, 0.053, 0.055) * (1.0 + grain.b + patch), shelter);
	float swath = smoothstep(-0.14, 0.06, field.g + clumps.b * 0.33 + 0.2 * grain.r);
	base *= mix(vec3(0.79,0.87,0.96), vec3(1.06,1.035,0.96), swath);
	ALBEDO = base * (1.0 - 0.19 * wet);
	ROUGHNESS = 0.94 - wet * 0.15;
}
