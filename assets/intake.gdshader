shader_type spatial;
uniform sampler2D flecks: filter_linear_mipmap_anisotropic, repeat_enable;
uniform int pattern;
uniform vec3 undercoat:source_color;
varying vec3 world_p;
varying vec3 world_n;

void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=MODEL_NORMAL_MATRIX*NORMAL;
}

float joint(vec2 p,float width){
	vec2 edge=abs(fract(p+.5)-.5);
	vec2 seam=smoothstep(vec2(width),vec2(width)+fwidth(p),edge);
	return 1.-min(seam.x,seam.y);
}

void fragment(){
	vec3 n=abs(normalize(world_n));
	vec2 p=n.y>.72?world_p.xz:(n.z>n.x?world_p.xy:world_p.zy);
	vec3 coarse=texture(flecks,p*.184).rgb;
	vec3 grain=texture(flecks,p*1.72).rgb;
	vec3 micro=texture(flecks,p*3.23).rgb;
	float marks=texture(flecks,p*vec2(.62,.073)).r;
	float run=texture(flecks,p*vec2(4.32,.279)).b;
	float scratches=smoothstep(.57,.74,.34*micro.r+.43*grain.r+.23*run);
	float flake=smoothstep(.63,.78,grain.r*.55+coarse.g*.32+micro.g*.19);
	vec3 color=undercoat;
	float bump=.008*micro.g+.016*grain.b;
	float wet=.5;
	float metal=0.;
	if(pattern==0){
		float seam=joint(p/.54,.012);
		float alt=mod(floor(p.x/.54)+floor(p.y/.54),2.);
		float pool=smoothstep(.43,.64,.65*coarse.r+.33*grain.g+.02*micro.r);
		color*=.66+.16*alt+.21*grain.b+.3*coarse.b;
		float line=1.-smoothstep(.032,.049,abs(abs(p.x)-2.07));
		color=mix(color,vec3(.39,.29,.12),line*(1.-flake));
		color*=1.-seam*.77;
		bump+=seam*.076;
		color*=1.-pool*.62;
		wet=.56-.41*pool+seam*.25;
	}else if(pattern==1){
		float y=p.y+.017*(grain.r-.5);
		float grout=joint(p*vec2(3.2,5.),.029);
		float skirt=1.-step(1.62,y);
		float stripe=step(1.68,y)-step(1.73,y);
		color=mix(vec3(.39,.38,.31),color,min(1.,skirt+stripe));
		color*=1.-.6*skirt*grout;
		color*=.36+.56*smoothstep(.0,.48,y)+.17*coarse.r;
		color*=1.-.62*smoothstep(3.,4.76,y);
		float stain=smoothstep(.44,.8,.41*coarse.r+.34*marks+.25*run);
		color=mix(color,vec3(.07,.046,.026),stain*(.59+.24*micro.r));
		color=mix(color,vec3(.12,.088,.061),flake*min(1.,skirt+.21));
		bump+=grout*.19*skirt+.026*run;
		wet=.83-.44*skirt+grout*.13;
	}else if(pattern==2){
		color=mix(color,vec3(.145,.055,.028),flake);
		color+=vec3(.062,.063,.059)*scratches;
		metal=.31;
		wet=.36+.29*run;
	}else if(pattern==3){
		float fold=sin(p.x*39.+.44*marks+1.1*cos(p.y*.87));
		color*=.72+.24*fold;
		color=mix(color,vec3(.11,.037,.025),smoothstep(.53,.73,.61*marks+.24*run+.19*grain.g));
		bump+=fold*.31;
		wet=.82;
	}
	color*=.62+.54*coarse.g+.19*grain.g+.07*micro.b;
	ALBEDO=color;
	ROUGHNESS=clamp(wet,.08,.97);
	METALLIC=metal;
	vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
	vec3 r=cross(b,NORMAL),s=cross(NORMAL,a);
	float det=dot(a,r);
	NORMAL=normalize(max(abs(det),.0000001)*NORMAL + sign(det)*(.037*dFdx(bump)*r+.037*dFdy(bump)*s));
}
