shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled;
uniform vec3 sky_tint = vec3(1.0);
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D basin : repeat_disable, filter_linear;
uniform float map_size;
uniform vec2 impact;
uniform vec3 wake;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
	float ocean = smoothstep(231.0,290.0,pos.y);
	VERTEX.y += ocean * (0.22*sin(pos.y*0.42+TIME*1.34+pos.x*0.12) + 0.07*cos(pos.x*0.38-TIME));
}

void fragment() {
	vec3 grid = texture(basin,pos/map_size+0.5).rgb;
	float depth = max(0.0,7.0 - grid.r*10.0);
	vec2 flow = grid.gb*2.0 - 1.0;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - vec3(pos.x,0.0,pos.y));
	float grazing = pow(1.0-abs(eye.y),3.0);
	vec2 current = pos - (flow*0.58+vec2(0.13,0.07))*TIME;
	vec2 broad = texture(brush,current*vec2(0.032,0.075)).rg - 0.5;
	vec2 fine = texture(brush,pos*vec2(0.118,0.49) + broad*0.18 + vec2(-0.031,0.11)*TIME).rg - 0.5;
	float broken = broad.r*0.63 + fine.g*0.37;
	float shallows = smoothstep(0.0,1.1,depth + 0.16*broken);
	vec3 color = mix(vec3(0.36,0.85,0.72),vec3(0.031,0.61,0.54),shallows);
	color = mix(color,vec3(0.006,0.157,0.375),smoothstep(0.91,4.8,depth));
	float shelf = texture(basin,(pos-eye.xz*(5.0+6.0*grazing)+fine*1.7)/map_size+0.5).r;
	float bank = smoothstep(0.69,0.86,shelf);
	color = mix(color,vec3(0.23,0.68,0.98),grazing*0.86);
	color = mix(color,vec3(0.022,0.33,0.35),bank*grazing*0.67);
	color += vec3(0.065,0.16,0.17)*broken;
	float shade = 1.0 - smoothstep(2.55,3.12,abs(pos.x+0.8+broken*0.83));
	shade *= 1.0-smoothstep(12.0,15.0,abs(pos.y+80.0));
	color *= mix(vec3(1.0),vec3(0.35,0.64,0.75),shade);
	float ribbons = sin(pos.y*5.9 + broad.g*12.0 - TIME*1.35 + fine.r*2.8);
	float light = smoothstep(0.88,1.0,ribbons)*smoothstep(0.11,0.26,broken);
	float shore = 1.0 - smoothstep(0.03,0.145,abs(depth-0.12+0.14*broken));
	float radius = distance(pos,wake.xy);
	float ripple = smoothstep(0.80,1.0,sin(13.0*radius - TIME*9.0 + fine.g));
	ripple *= wake.z * (1.0-smoothstep(0.28,2.35,radius));
	float pool = length((pos-impact)*vec2(0.34,1.0));
	float foam = 1.0 - smoothstep(1.6,4.4,pool+broad.g+fine.r);
	foam = max(foam,smoothstep(0.90,1.0,sin(pool*4.0-TIME*3.6+broad.g*3.0))*(1.0-smoothstep(2.2,7.0,pool)));
	float white = clamp(foam + shore*(0.22 + broad.r*0.48) + ripple + light*(1.0-shade),0.0,1.0);
	float mist = smoothstep(300.0,790.0,distance(pos,CAMERA_POSITION_WORLD.xz));
	ALBEDO = sky_tint*mix(mix(color,vec3(0.89,1.0,1.0),white),vec3(0.64,0.84,1.0),mist);
	ALPHA = mix(mix(0.22,0.95,smoothstep(0.0,1.45,depth)),1.0,max(white,0.61*grazing));
}
