shader_type spatial;

uniform sampler2D field_tex : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_coord;

void vertex(){
	world_coord=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p=world_coord.xz;
	vec3 large=texture(field_tex,p*.085).rgb;
	vec3 grain=texture(field_tex,p*.61).rgb;
	vec3 grit=texture(field_tex,p*3.57).rgb;
	vec2 seam=abs(fract(p/3.+.5)-.5);
	float joint=1.-smoothstep(.0012,.004,min(seam.x,seam.y));
	float stain=smoothstep(.45,.69,large.g*.55+grain.r*.37+grit.r*.08);
	float oil=smoothstep(.58,.688,large.r*.34+grain.g*.51+grit.b*.15);
	float water=smoothstep(.48,.56,large.b*.62+grain.b*.32+grit.g*.06);
	vec3 base=vec3(.134,.144,.137)*(.36+.51*large.g+.68*grain.g+.43*grit.b);
	base=mix(base,vec3(.11,.062,.025),stain*.47);
	base=mix(base,vec3(.019,.024,.022),oil*.67);
	base*=1.-joint*.79;
	ALBEDO=base*(1.-water*.64);
	ROUGHNESS=mix(.66+.26*grain.r,.058+.053*grit.g,max(water,oil));
	METALLIC=.17+oil*.16;
	vec2 n=(grit.rg-.5)*.24+(grain.rg-.5)*.099;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(n.x,0.,n.y)*(1.-water*.94));
}
