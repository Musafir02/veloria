shader_type spatial;
render_mode unshaded, blend_mix;

uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D basin : repeat_disable, filter_linear;
uniform float map_size;
uniform vec2 impact;
uniform vec3 wake;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
}

void fragment() {
	vec3 grid = texture(basin, pos / map_size + 0.5).rgb;
	float depth = 7.0 - grid.r * 10.0;
	vec2 flow = grid.gb * 2.0 - 1.0;
	vec2 uv = pos * vec2(0.062, 0.17);
	vec2 drift = vec2(-0.047, 0.019) * TIME;
	float paint = texture(brush, uv + drift).r;
	float flecks = texture(brush, uv * 2.1 - drift * 0.6).g;
	float wave = sin(pos.y * 4.0 + paint * 9.0 + TIME) + cos(pos.x * 1.8 + flecks * 7.0 - TIME);
	float current = sin(pos.x * 2.5 + paint * 5.0 - TIME * 4.1) + sin(pos.y * 5.0 + flecks * 6.0 - TIME * 3.5 * flow.y);
	wave = mix(wave, current, length(flow));
	float glint = smoothstep(1.78, 1.98, wave);
	vec3 color = mix(vec3(0.04,0.74,0.62), vec3(0.008,0.22,0.38), smoothstep(0.1, 5.8, depth));
	float horizon = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	color = mix(color, vec3(0.37,0.79,0.96), horizon * 0.76);
	color *= 0.85 + 0.16 * paint + 0.07 * wave;
	float beach = 1.0 - smoothstep(0.055, 0.19, abs(depth - 0.24 + 0.1 * wave));
	float radius = distance(pos, wake.xy);
	float ripple = smoothstep(0.76, 1.0, sin(13.0 * radius - TIME * 9.0 + paint));
	ripple *= wake.z * (1.0 - smoothstep(0.28, 2.35, radius));
	float pool = length((pos - impact) * vec2(0.34, 1.0));
	float foam = 1.0 - smoothstep(1.4, 4.3, pool + wave * 0.56 + paint);
	foam = max(foam, smoothstep(0.88, 1.0, sin(pool * 4.0 - TIME * 3.6 + paint * 2.0)) * (1.0 - smoothstep(2.2, 7.0, pool)));
	float white = clamp(foam + beach * 0.87 + ripple + glint * 0.64, 0.0, 1.0);
	ALBEDO = mix(color, vec3(0.86, 1.0, 1.0), white);
	ALPHA = mix(mix(0.35, 0.97, smoothstep(0.0, 2.8, depth)), 1.0, max(white, horizon));
}
