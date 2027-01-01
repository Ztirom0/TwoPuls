shader_type spatial;
render_mode cull_back;
uniform sampler2D grain_map: filter_linear_mipmap,repeat_enable;
uniform vec3 indicator:source_color;
uniform float glow=.4;
varying vec3 local;
varying vec3 weights;
void vertex(){
	local=VERTEX;
	weights=pow(abs(NORMAL),vec3(3.));
	weights/=max(.001,dot(weights,vec3(1.)));
}
vec3 grain(vec3 p){
	return texture(grain_map,p.yz).rgb*weights.x
		+texture(grain_map,p.zx).rgb*weights.y
		+texture(grain_map,p.xy).rgb*weights.z;
}
void fragment(){
	int kind=int(UV.x+.5);
	vec3 grain1=grain(local*7.);
	vec3 grit=grain(local*1.07);
	vec3 pore=grain(local*26.);
	float dirt=smoothstep(.32,.68,grit.r*.7+grain1.g*.30);
	float wear=smoothstep(.52,.78,grit.g*.56+.44*grain1.r);
	float thread=sin(local.z*3250.)*sin((local.x+local.y)*3040.);
	float edge=1.-clamp(UV.y,0.,1.);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float reflectance=.34;
	float rough=.5;
	float metal=0.;
	float bump=.24;
	vec3 light=vec3(0.);
	if(kind<=1){
		base*=.59+.69*grain1.b+.31*pore.r;
		base=mix(base,vec3(.39,.256,.139),wear*(.25+.72*edge));
		rough=(kind==0?.33:.54)+.21*grain1.g;
		bump=.32;
	} else if(kind==3||kind==7){
		base*=.71+.51*grain1.g+.12*thread;
		rough=.78;
		bump=.38;
	} else if(kind==2){
		base*=.74+.44*grain1.r;
		rough=.36+.14*grit.b;
		base=mix(base,vec3(.28,.22,.15),wear*(.12+edge*.43));
		bump=.16;
	} else if(kind==4){
		rough=.25+.23*grain1.r;
		metal=.74;
		bump=.15;
	} else if(kind==6){
		base=indicator*.41;
		light=indicator*glow;
		bump=0.;
		rough=.19;
	} else if(kind==8){
		rough=.24;
		light=base*.12;
	}
	base*=(1.-dirt*.57)*(1.-edge*.48);
	ALBEDO=base;
	METALLIC=metal;
	SPECULAR=reflectance;
	ROUGHNESS=rough;
	NORMAL=normalize(NORMAL+bump*(pore-.5+grain1*.52-.26));
	EMISSION=light+base*.057;
}
