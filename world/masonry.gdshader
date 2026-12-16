shader_type spatial;
render_mode specular_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 face = abs(facing.x) > abs(facing.z) ? world.zy : world.xy;
	if (abs(facing.y) > 0.84) { face = world.xz; }
	vec3 paint = texture(brush,face * 0.24).rgb;
	vec3 base = COLOR.rgb;
	float wear = 0.78 + paint.g * 0.42;
	if (base.r > 0.125 && abs(base.r-base.g) < 0.29 && base.b < base.g * 1.25) {
		vec2 block = face * vec2(0.88,2.08) + 0.036 * paint.r;
		block.x += 0.49 * mod(floor(block.y),2.0);
		vec2 seam = 0.5 - abs(fract(block) - 0.5);
		float edge = min(seam.x*2.0,seam.y);
		float brick = texture(brush,floor(block)*0.071).r;
		float mortar = mix(0.6,1.0,smoothstep(0.0,0.054,edge));
		wear *= (0.77+0.39*brick) * mix(mortar,1.0,smoothstep(0.09,0.6,fwidth(block.y)));
	} else {
		wear *= 0.68 + 0.57 * texture(brush,face * vec2(0.81,0.17)).b;
	}
	ALBEDO = base * wear;
}
