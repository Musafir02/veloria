shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float height;
uniform bool crown;
uniform bool archipelago = false;
uniform bool broadleaf = false;
uniform bool wood;
uniform bool golden;
uniform bool meadow;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 tint;
varying vec2 field;
varying float lift;
varying float exposure;

void vertex() {
	lift = clamp(VERTEX.y / height,0.0,1.0);
	if (broadleaf) {
		// The bark and crown share a bend so the leaves stay on their branches.
		vec2 seed = sin(MODEL_MATRIX[3].xz * vec2(1.56, 0.69));
		float flare = 1.0 - smoothstep(0.0, 0.15, lift);
		VERTEX.xz *= 1.0 + 0.22 * flare;
		VERTEX.xz += height * lift * (0.064 * seed + 0.116 * (1.0 - lift) * seed.yx);
		VERTEX.y += dot(seed, VERTEX.xz) * smoothstep(0.36, 0.76, lift) * 0.14;
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	field = world.xz;
	vec3 radial = mat3(MODEL_MATRIX) * (VERTEX/height - vec3(0.0,0.72,0.0));
	exposure = dot(normalize(radial+vec3(0.0001)),vec3(0.64,0.68,0.36));
	float wave = sin(dot(world.xz,vec2(0.77,0.36)) - TIME * 2.3);
	float flutter = sin(dot(world.xz,vec2(2.2,1.75)) - TIME * 3.9);
	float bend = (wave + 0.29 * flutter) * lift * lift;
	if (!wood) {
		VERTEX.xz += vec2(0.11,0.042) * bend * height * (crown ? 0.19 : 1.0);
		NORMAL = normalize(vec3(NORMAL.x * 0.34,0.91 + abs(NORMAL.y)*0.35,NORMAL.z * 0.34));
	}
	tint = COLOR.rgb;
	if (!crown && !wood) {
		vec3 d = world - CAMERA_POSITION_WORLD;
		float d2 = dot(d,d);
		VERTEX *= smoothstep(1.3,6.0,d2) * (1.0 - smoothstep(625.0,1296.0,d2));
	}
}

void fragment() {
	if (crown && -VERTEX.z < (archipelago && !broadleaf ? 1.3 : 4.5)) {
		discard;
	}
	vec4 paint = texture(atlas,UV);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	vec3 pigment = paint.rgb;
	if (crown) {
		float leaf = max(pigment.g,pigment.r);
		vec2 patches = texture(noise,field*0.19+vec2(0.23,0.51)*lift).rg - 0.5;
		float sun = smoothstep(0.41,1.00,lift + 0.26*exposure + 0.45*patches.g + 0.22*(leaf-0.25));
		sun = mix(sun,floor(sun*4.99)*0.25,0.42);
		vec3 green = mix(vec3(0.008,0.117,0.114),vec3(0.43,0.86,0.208),sun);
		if (archipelago) {
			float rim = smoothstep(0.37, 0.82, paint.a) * (1.0 - smoothstep(0.82, 0.99, paint.a));
			float bounce = smoothstep(-0.22, 0.34, patches.g + 0.51 * (leaf - 0.2));
			vec3 shadow = mix(vec3(0.031, 0.093, 0.066), vec3(0.124, 0.284, 0.067), bounce);
			green = mix(shadow, vec3(0.34, 0.52, 0.11), sun);
			green = mix(green, vec3(0.48, 0.47, 0.108), smoothstep(0.62, 0.93, sun) * (0.55 + 0.45 * patches.r));
			green += vec3(0.059, 0.057, 0.013) * rim * sun;
		}
		vec3 gold = mix(vec3(0.24,0.041,0.067),vec3(1.0,0.64,0.245),sun);
		pigment = (golden ? gold : green) * (0.75 + leaf * 1.14 + 0.45*patches.r);
	} else if (wood) {
		vec3 base = archipelago ? vec3(1.32, 1.04, 0.72) : vec3(0.45,0.61,0.78);
		pigment *= mix(base, vec3(0.92,0.94,0.96),smoothstep(0.0,0.5,lift));
	} else if (meadow) {
		float noise_level = texture(noise,field / 20.0).r;
		vec3 root = vec3(0.06,0.35,0.18);
		vec3 tip = vec3(0.90,1.12,0.34);
		pigment = mix(root,tip,lift) * mix(root,tip,noise_level) * (0.54 + paint.g);
	} else if (!wood) {
		pigment *= mix(vec3(0.48,0.68,0.59),vec3(1.12,1.1,1.0),lift);
	}
	ALBEDO = pigment * tint;
}
