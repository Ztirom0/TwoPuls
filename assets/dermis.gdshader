shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int region=0;

uniform vec2 glance=vec2(0.);
varying vec3 rest_position;
void vertex(){
	rest_position=region>=2 ? VERTEX : vec3(UV,UV2.x);
	if(region==3){
		float t=TIME*4.2+VERTEX.y*10.4+VERTEX.x*21.;
		VERTEX.xz+=UV.y*UV.y*vec2(.014*sin(t),.012*cos(t*.81));
	}
}
float oval(vec2 a, vec2 size) {return length(a/size);}
float mark(float radius,float outer,float dist){return 1.-smoothstep(radius,outer,dist);}
void fragment(){
	vec3 p=rest_position;
	vec2 q=vec2(abs(p.x),p.y);
	vec2 uv=p.xy+p.z*vec2(.31,.43);
	vec3 stain=texture(grain,uv*2.7).rgb;
	vec3 fleck=texture(grain,uv*15.).rgb;
	vec3 fine=texture(grain,uv*57.).rgb;
	vec3 c=vec3(0.);
	float wet=.05;
	float ao=clamp(COLOR.r*1.1-.12,.15,1.);
	float fracture=abs(.52-stain.r-.13*(fleck.g-.5));
	float vein=mark(.001,.017,fracture);
	if(region==2){
		vec2 orb=(p.xy-glance)/vec2(.009,.0099);
		float r=length(orb);
		float a=atan(orb.y,orb.x);
		float streak=(.64+.16*sin(a*53.+sin(a*5.)*3.)+.11*sin(a*31.+r));
		c=vec3(.069,.034,.022)*(.45+.93*stain.r);
		c=mix(c,vec3(.005,.001,.004),min(1.,smoothstep(.79,1.67,r)+.12*vein));
		vec3 iris=vec3(.46,.395,.27)*streak*mark(.79,1.,r);
		c=mix(c,iris,mark(.9,1.01,r));
		c*=smoothstep(.38,.47,r);
		float reflection=mark(.075,.19,length(orb-vec2(-.32,.37)));
		EMISSION=c*.46+vec3(1.,.86,.75)*reflection*2.1;
		wet=1.;
		ao=1.;
	}else if(region==1){
		float front=smoothstep(.04,.115,p.z);
		float eye=oval(q-vec2(.061,.036+.093*q.x),vec2(.043,.024));
		float lips=oval(q-vec2(.002,-.092),vec2(.062,.054));
		float u=texture(grain,vec2(p.x*11.+p.y*.69,p.y*.63)).r;
		float tear=mark(.0,.046,abs(q.x-.062+.016*p.y))*smoothstep(.38,.72,u)*smoothstep(-.14,.043,p.y);
		float temple=smoothstep(.075,.13,q.x)*smoothstep(-.051,.109,p.y);
		float pores=clamp(.27+.5*stain.r+.21*fleck.g+.14*fine.b,.08,.92);
		c=mix(vec3(.146,.058,.044),vec3(.369,.302,.232),pores);
		c*=.32+.71*smoothstep(.23,.72,stain.r+.18*fleck.g);
		c=mix(c,vec3(.044,.014,.006),vein*(.21+.53*temple));
		float seam=p.x+.034-.015*sin(p.y*25.)+.19*p.y+.002*sin(p.y*295.)+.001*fleck.g;
		float wound=mark(.0006,.0028,abs(seam))*smoothstep(.057,.082,p.y)*front;
		float bruising=mark(.0001,.0085,abs(seam))*smoothstep(.054,.072,p.y)*front;
		float lip=mark(.98,1.41,lips+.17*(stain.b-.4));
		float shadow=mark(.78,1.82,eye+.27*(stain.g-.5));
		float running=smoothstep(.038,.148,-p.y)*mark(.022,.082,q.x)*(.46+.49*u);
		float blotch=clamp(.77*tear+.81*lip+.71*shadow+.79*bruising+running,.0,1.)*smoothstep(.03,.095,p.z);
		c=mix(c,vec3(.053,.009,.006)*(.52+.86*fleck.g),blotch);
		float dark=max(wound,max(mark(.91,1.18,eye),mark(1.,1.24,lips)))*smoothstep(.023,.085,p.z);
		c=mix(c,vec3(.008,.002,.001),dark);
		float nostril=oval(q-vec2(.013,-.018+.25*(q.x-.013)),vec2(.008,.0047));
		c*=1.-.94*mark(.77,1.41,nostril)*smoothstep(.156,.167,p.z);
		float furrow=sin(p.y*416.+4.*sin(p.x*45.)+2.6*stain.b);
		c*=1.-.13*furrow*smoothstep(.079,.111,p.y)*front;
		wet=clamp(.083+.47*blotch+.15*dark,.0,.87);
		float cut=mark(.058,.096,p.z)*mark(.85,1.35,lips)*smoothstep(-.009,.025,p.z);
		float mucosa=mark(.039,.099,p.z)*mark(.91,1.19,lips);
		c=mix(c,vec3(.034,.004,.002)*fleck.b,max(cut,mucosa));
		float run=texture(grain,vec2(p.x*12.3+p.y*.85,p.y*.78)).g;
		float smear=(mark(.011,.033,abs(q.x-.069+sin(54.*p.y)*.002))+.5*mark(.0,.017,abs(q.x-.036-p.y*.16)))*front;
		smear*=smoothstep(-.145,.009,p.y)*mark(.0,.036,p.y)*smoothstep(.39,.65,run);
		c=mix(c,vec3(.021,.002,.001),smear);
		wet+=smear*.26;
	}else if(region==3){
		float strand=texture(grain,vec2(UV.x*1.1,UV.y*.032)+p.x*.47).g;
		c=vec3(.022,.014,.011)*(.26+.91*strand);
		wet=.36+.14*strand;
		ao=1.;
	}else if(region==4){
		float stain1=texture(grain,p.xy*1.43).r;
		float stain2=texture(grain,p.xy*33.).r;
		vec3 natural=mix(vec3(.053,.035,.021),vec3(.264,.21,.139),stain2);
		c=mix(vec3(.04,.003,.001),natural,smoothstep(.35,.76,stain1+stain2*.15));
		c*=smoothstep(-.31,-.033,p.y)*.39+.29;
		ao=1.;
		wet=.08+.21*stain1;
	}else{
		vec3 stria=texture(grain,uv*vec2(7.,.84)+.043*stain.rg).rgb;
		float stretch=smoothstep(.29,.64,stria.r+.19*fleck.g);
		c=mix(vec3(.035,.014,.009),vec3(.181,.133,.093),.33*stretch+.39*stain.b+.27*fleck.r);
		c*=.44+.61*smoothstep(.15,.83,stain.r);
		float chest=mark(.015,.13,q.x)*smoothstep(1.09,1.47,p.y)*smoothstep(.017,.107,p.z);
		float blood=clamp(.08*vein+.47*(1.-ao)+smoothstep(.29,.92,stain.g+.1*stria.r)+chest*.67,0.,1.);
		c=mix(c,vec3(.054,.008,.004)*(.29+.78*stretch),blood);
		wet=.19+.42*blood;
		c*=.55+.45*smoothstep(.48,.81,p.y);
	}
	ALBEDO=c*ao*ao;
	ROUGHNESS=mix(.59,.145,wet)+.07*(fine.b-.5);
	SPECULAR=region==3 ? .077 : .23+.09*wet;
	float bump=region==2 ? .017 : (region==1 ? .19 : .173);
	NORMAL=normalize(NORMAL + bump*((fleck-.5)*.81+(fine-.5)*.49+(stain-.5)*.48));
}
