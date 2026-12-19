shader_type sky;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform bool archipelago = false;
uniform float daylight = 1.0;
uniform float dusk = 0.0;
uniform float storm = 0.0;
uniform float aurora = 0.0;
uniform vec3 solar;

float star(vec2 p) {
	vec2 cell = floor(p);
	float seed = fract(sin(dot(cell,vec2(14.71, 92.73))) * 4321.31);
	return step(0.973, seed) * (1.0 - smoothstep(0.01, 0.15, length(fract(p) - 0.5)));
}

// A distant snow range beyond the playable map, seen from the high pass.
// Layer sharp crests over wider foothills and let the valley mist hide their base.
vec3 alpine_horizon(vec3 sky, vec3 dir, float altitude) {
	float azimuth = atan(dir.z, dir.x);
	float y = dir.y + (altitude - 570.0) * 0.00016;
	float peak = 0.15 - abs(fract(azimuth * 1.65 + 0.95) - 0.5) * 0.25;
	peak -= 0.048 * abs(sin(azimuth * 22.0)) + 0.018 * abs(sin(azimuth * 53.0));
	vec3 grain = texture(brush, vec2(azimuth * 1.6, y * 0.8)).rgb - 0.5;
	peak += grain.r * 0.078;
	float cut = peak - y;
	float spine = sin(azimuth * 57.0 + y * 42.0 + grain.g * 3.4);
	float snow = smoothstep(0.012, 0.08, y + 0.05 * spine + grain.b * 0.24);
	vec3 cliffs = mix(vec3(0.16, 0.3, 0.51), vec3(0.51, 0.68, 0.85), 0.48 + 0.31 * spine + grain.g);
	vec3 mountains = mix(cliffs, vec3(0.93, 0.95, 0.98), snow * (0.81 + 0.19 * spine));
	float hill = 0.025 * sin(15.0 * azimuth) - 0.067 + grain.g * 0.045;
	mountains = mix(mountains, vec3(0.19, 0.36, 0.42) + grain.r * 0.31, smoothstep(-0.002, 0.002, hill - y));
	float mist = 1.0 - smoothstep(-0.16, 0.05, y + grain.g * 0.068);
	mountains = mix(mountains, vec3(0.63, 0.79, 0.94), 0.23 + 0.67 * mist);
	mountains *= mix(vec3(0.085, 0.12, 0.22), vec3(1.0), daylight);
	return mix(sky, mountains, smoothstep(-0.002, 0.002, max(cut, hill - y)));
}

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec2 p = EYEDIR.xz / (0.18 + h);
	vec3 horizon = mix(vec3(0.054,0.094,0.195),vec3(0.46,0.863,1.0),daylight);
	horizon = mix(horizon, vec3(1.0,0.45,0.23), dusk);
	vec3 zenith = mix(vec3(0.006,0.012,0.061),vec3(0.007,0.238,0.686),daylight);
	if (archipelago) {
		zenith = mix(zenith, vec3(0.076, 0.306, 0.716), daylight);
		horizon = mix(horizon, vec3(0.73, 0.85, 0.98), daylight * (1.0 - dusk));
	}
	vec3 sky_color = mix(horizon, zenith, smoothstep(0.0,0.48,pow(h,0.71)));
	vec2 drift = vec2(0.0037,-0.0012) * TIME;
	vec2 uv = p * 0.143 + drift;
	float large = texture(brush,uv).r;
	float small = texture(brush,uv * 2.48 + drift).r;
	float field = 0.62 * large + 0.26 * small + 0.12 * texture(brush,uv * 6.9).r;
	float edge = smoothstep(0.537,0.555,field + storm * 0.13);
	float light = smoothstep(0.545,0.638,field + 0.095 * h - 0.070 * small);
	if (archipelago) {
		edge = smoothstep(0.511, 0.539, field + storm * 0.13);
		light = smoothstep(0.53, 0.655, field + 0.063 * h - 0.062 * small);
	}
	vec3 cloud = mix(vec3(0.45,0.76,0.97),vec3(1.0,0.98,0.93),light);
	if (archipelago) {
		cloud = mix(vec3(0.49, 0.59, 0.81), vec3(1.0, 0.937, 0.805), light);
	}
	float silver = smoothstep(0.50,0.59,texture(brush,uv + vec2(0.008,-0.013)).r);
	cloud += vec3(0.20,0.16,0.09) * (1.0 - silver);
	cloud = mix(cloud,vec3(1.0,0.61,0.42),dusk * 0.6);
	cloud *= mix(vec3(0.063,0.092,0.155),vec3(1.0),daylight);
	float sun = max(dot(EYEDIR,solar),0.0);
	float moon = max(dot(EYEDIR,-solar),0.0);
	float band = h - 0.34 - 0.12 * sin(5.0 * p.x + TIME * 0.25 + large);
	float ribbon = exp(-abs(band) * 10.0) * texture(brush, vec2(p.x * 1.5, h * 0.15 + TIME * 0.013)).r;
	sky_color += (1.0-daylight) * (1.0-dusk) * (star(p * 92.0) * smoothstep(0.04,0.32,h) + smoothstep(0.9988,0.9992,moon) + 0.18 * pow(moon,56.0));
	sky_color += vec3(0.07,0.92,0.68) * ribbon * aurora;
	sky_color += vec3(1.0,0.84,0.48) * (0.43 * pow(sun,13.0) + 2.0 * smoothstep(0.998,0.999,sun));
	vec3 lit = mix(sky_color,cloud,edge * smoothstep(0.0,0.136,h));
	if (archipelago && EYEDIR.y < 0.24 && EYEDIR.x > 0.0 && POSITION.y > 435.0) {
		float range = smoothstep(435.0, 545.0, POSITION.y) * smoothstep(0.0, 0.42, EYEDIR.x);
		lit = mix(lit, alpine_horizon(lit, EYEDIR, POSITION.y), range);
	}
	COLOR = mix(lit, vec3(0.18,0.25,0.34) * (0.25+daylight) * (0.45+field), storm * 0.8);
}
