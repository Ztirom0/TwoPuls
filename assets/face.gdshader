shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field_tex : repeat_enable, filter_linear_mipmap;
varying vec3 mask;
float ellipse(vec2 p, vec2 center, vec2 r){
	return length((p-center)/r);
}
void vertex(){
	vec2 p=vec2(abs(VERTEX.x),VERTEX.y);
	float front=smoothstep(.02,.09,VERTEX.z);
	float brow=ellipse(p,vec2(.064,.061+p.x*.18),vec2(.079,.026));
	float eye=ellipse(p,vec2(.061,.036+p.x*.08),vec2(.043,.024));
	float cheek=ellipse(p,vec2(.089,-.014),vec2(.052,.031));
	float nose=ellipse(p,vec2(0.,.004),vec2(.026,.066));
	float mouth=ellipse(p,vec2(0.,-.118),vec2(.065,.092));
	float relief=.027*exp(-brow*brow)-.042*exp(-eye*eye)+.025*exp(-cheek*cheek)+.029*exp(-nose*nose)-.04*exp(-mouth*mouth);
	VERTEX.z+=front*(relief+.003*sin(p.x*190.)*sin(p.y*60.));
	VERTEX.x*=.8+.17*smoothstep(-.16,.06,p.y);
	mask=VERTEX;
}
void fragment(){
	vec2 p=vec2(abs(mask.x),mask.y);
	vec3 m=texture(field_tex,mask.xy*3.4).rgb;
	vec3 f=texture(field_tex,mask.xy*8.6).rgb;
	float side=step(0.,mask.x);
	float front=smoothstep(.014,.093,mask.z);
	float e=ellipse(p,vec2(.057,.035+p.x*.11),vec2(.049,.024));
	float mouth=ellipse(p,vec2(0.,-.116),vec2(.055,.078));
	float tear=texture(field_tex,vec2(mask.x*8.7+mask.y*.62,mask.y*.53)).r;
	float streak=(1.-smoothstep(.0,.057,abs(p.x-.061)))*smoothstep(.48,.75,tear)*smoothstep(-.156,.03,p.y);
	float skin=clamp(.24+.54*m.x+.29*f.g+.16*m.b,.06,1.);
	vec3 col=mix(vec3(.12,.059,.046),vec3(.69,.61,.48),skin);
	col*=.49+.51*smoothstep(.34,.61,m.r+.15*f.g);
	float scar=abs(mask.x+.1*sin(mask.y*6.2)+.066+.003*sin(145.*mask.y)+.004*f.g);
	col=mix(col,vec3(.098,.023,.012),1.-smoothstep(.0008,.003,scar));
	col=mix(col,vec3(.035,.007,.006),front*clamp(streak+.72*(1.-smoothstep(.67,1.98,e))+.93*(1.-smoothstep(.8,1.66,mouth)),0.,1.));
	col=mix(col,vec3(.003,.002,.003),front*(1.-smoothstep(.69,.99,e+m.g*.24)));
	ALBEDO=col;
	ROUGHNESS=.39+.56*f.g;
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=normalize(mix(NORMAL,n*sign(dot(n,NORMAL)),.74)+vec3(f.rg-.5,0.)*.29);
}
