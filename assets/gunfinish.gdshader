shader_type spatial;
uniform sampler2D flecks:filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool wood;
varying vec3 local;
varying vec3 facing;
void vertex(){
	local=VERTEX;
	facing=NORMAL;
}
void fragment(){
	vec3 side=abs(facing);
	vec2 uv=side.x>side.y?local.zy:local.xy;
	vec3 wear=texture(flecks,uv*4.6).rgb;
	vec3 grain=texture(flecks,uv*vec2(17.,3.)).rgb;
	float cut=smoothstep(.641,.718,.32*grain.r+.42*wear.r+.26*wear.b);
	if(wood){
		float radius=length(local.xz-vec2(.061,.019));
		float bands=sin(radius*1042.+wear.r*3.6+grain.r*2.7+local.y*21.);
		vec3 hue=mix(vec3(.051,.012,.006),vec3(.204,.071,.025),.55*wear.r+.11*bands+.29*grain.b);
		ALBEDO=mix(hue,vec3(.23,.132,.068),cut*.73);
		ROUGHNESS=.42+.195*grain.g;
	}else{
		vec3 steel=mix(vec3(.043,.051,.056),vec3(.131,.152,.176),wear.r);
		float edge=smoothstep(.015,.39,1.-max(max(side.x,side.y),side.z));
		ALBEDO=mix(steel,vec3(.24,.229,.204),cut*.91+edge*.32);
		ROUGHNESS=.289+.219*grain.g;
		METALLIC=.77;
	}
	NORMAL=normalize(NORMAL+.068*(grain.rgb-.5));
}
