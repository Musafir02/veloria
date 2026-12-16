shader_type spatial;
render_mode specular_disabled, world_vertex_coords;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying float top;

void vertex() {
	p = VERTEX;
	top = NORMAL.y;
}

void fragment() {
	vec2 uv = vec2(p.x+p.z*0.57-p.y*0.29,p.y+p.x*0.09);
	vec2 grit = texture(brush,uv*vec2(0.079,0.034)).rg-0.5;
	float cut = texture(terrain,uv*vec2(0.097,0.038)+0.064*grit).b;
	float vein = smoothstep(0.15,0.31,cut+grit.x*0.25);
	float band = floor(clamp(cut+grit.y*0.28,0.0,0.99)*4.0)/3.0;
	vec3 slate = mix(vec3(0.19,0.26,0.37),vec3(0.61,0.58,0.49),0.35*band+0.65*vein);
	vec3 stone = mix(slate,COLOR.rgb,0.45)*(0.79+0.38*cut+0.33*grit.y);
	float moss = smoothstep(0.61,0.83,top + 0.48*grit.r + 0.25*(cut-0.5));
	vec3 turf = mix(vec3(0.058,0.24,0.13),vec3(0.39,0.62,0.084),smoothstep(-0.2,0.25,grit.g+cut*0.28));
	ALBEDO = mix(stone,turf,moss)*mix(vec3(0.45,0.64,0.81),vec3(1.0),smoothstep(0.04,0.7,p.y));
}
