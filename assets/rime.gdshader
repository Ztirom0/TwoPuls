shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float metal=0.;
uniform float snow=.45;
uniform float pane=0.;
varying vec3 wp;
varying vec3 wn;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 n=abs(wn);
	vec2 uv=n.y>.76?wp.xz:(n.z>n.x?wp.xy:wp.zy);
	vec3 grain=texture(pat,uv*.29).rgb;
	vec3 mist=texture(pat,uv*.071).rgb;
	float cloud=mist.g*.55+grain.r*.33+texture(pat,uv*1.14).g*.12;
	float streak=texture(pat,uv*vec2(.96,.075)).b;
	float rim=clamp(snow+(wn.y*.22)+.39*(streak-.5)+.72*(cloud-.48),.0,1.);
	float frost=smoothstep(.43,.64,rim);
	float flake=texture(pat,uv*2.7).g;
	vec3 coat=mix(vec3(.095,.21,.25),vec3(.76,.88,.94),smoothstep(.26,.86,cloud+.21*(flake-.5)));
	ALBEDO=mix(tint*(.48+grain.r*.82),coat,frost);
	ROUGHNESS=mix(.22+.39*cloud,.16+frost*.5,pane);
	METALLIC=metal*(1.-frost*.92);
	SPECULAR=.64;
	NORMAL_MAP=vec3(.5+(grain.rg-.5)*(.21+.21*frost)+.085*(mist.rb-.5),1.);
	EMISSION=vec3(.006,.013,.017)*frost;
}
