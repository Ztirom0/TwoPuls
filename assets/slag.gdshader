shader_type spatial;
uniform sampler2D flecks:filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	bool vertical=abs(wn.y)<.6;
	vec2 uv=vertical?vec2(wp.x+wp.z,wp.y+TIME*2.7):wp.xz+vec2(0.,TIME*.39);
	vec3 m=texture(flecks,uv*.26).rgb;
	vec3 n=texture(flecks,uv*.47+m.rg*.11+vec2(.032*TIME,0.)).rgb;
	float heat=.58*m.r+.42*n.g+.044*sin(wp.z*4.+TIME*2.1);
	float crust=1.-smoothstep(.27,.53,heat);
	vec3 hot=mix(vec3(1.,.075,.003),vec3(1.,.457,.028),smoothstep(.41,.78,heat));
	EMISSION=hot*mix(.026,1.82+heat,1.-crust);
	ALBEDO=vec3(.095,.021,.009);
	ROUGHNESS=.64;
}
