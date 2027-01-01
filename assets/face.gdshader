shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field_tex : repeat_enable, filter_linear_mipmap;
uniform int mode=0;
uniform float gape=0.;
uniform vec3 tint : source_color;
varying vec3 mask;
float ellipse(vec2 p, vec2 center, vec2 r){
	return length((p-center)/r);
}

void vertex(){
	mask=VERTEX;
	if(mode==0){
		vec2 p=vec2(abs(VERTEX.x),VERTEX.y);
		float front=smoothstep(.02,.09,VERTEX.z);
		float brow=ellipse(p,vec2(.064,.061+p.x*.18),vec2(.079,.026));
		float eye=ellipse(p,vec2(.061,.036+p.x*.08),vec2(.043,.024));
		float cheek=ellipse(p,vec2(.089,-.014),vec2(.052,.031));
		float nose=ellipse(p,vec2(0.,.004),vec2(.026,.066));
		float mouth=ellipse(p,vec2(0.,-.101),vec2(.064,.062));
		float mandible=smoothstep(.056,.146,-p.y);
		float relief=.027*exp(-brow*brow)-.042*exp(-eye*eye)+.025*exp(-cheek*cheek)+.029*exp(-nose*nose);
		relief+=.012*exp(-pow(abs(mouth-1.11)*5.,2.))-.018*exp(-mouth*mouth);
		relief-=.007*exp(-pow(abs(p.x-.052+.19*p.y)*150.,2.))*smoothstep(.0,.06,-p.y);
		relief+=.0008*sin(420.*p.y+93.*p.x)*smoothstep(.055,.107,p.y);
		VERTEX.z+=front*(relief+.002*sin(p.x*190.)*sin(p.y*60.)-.009*mandible*gape);
		VERTEX.y-=mandible*.048*gape;
		VERTEX.x*=.8+.17*smoothstep(-.16,.06,p.y);
	} else if(mode>=6){
		float jaw=smoothstep(.056,.146,-mask.y);
		VERTEX.y-=jaw*.048*gape;
		VERTEX.z-=jaw*.009*gape;
		VERTEX.x+=.0015*sin(TIME*9.+mask.y*114.)*sin(UV.y*3.14159);
	} else if(mode==4){
		float curl=TIME*4.2+VERTEX.y*8.4+VERTEX.x*31.;
		VERTEX.xz+=UV.y*UV.y*vec2(.018*sin(curl),.016*cos(curl*.73));
	}
}

void fragment(){
	vec2 uv=mask.xy+mask.z*vec2(.34,.08);
	vec3 m=texture(field_tex,uv*3.4).rgb;
	vec3 f=texture(field_tex,uv*13.7).rgb;
	float rough=.65;
	vec3 col=tint;
	if(mode==0){
		vec2 p=vec2(abs(mask.x),mask.y);
		float front=smoothstep(.014,.093,mask.z);
		float e=ellipse(p,vec2(.057,.035+p.x*.11),vec2(.049,.024));
		float mouth=ellipse(p,vec2(0.,-.101),vec2(.064,.062));
		if(mask.z>.02 && mouth<1.+.087*(m.g-.5)){discard;}
		float tear=texture(field_tex,vec2(mask.x*8.7+mask.y*.62,mask.y*.53)).r;
		float streak=(1.-smoothstep(.0,.048,abs(p.x-.061)))*smoothstep(.33,.64,tear)*smoothstep(-.158,.032,p.y);
		float temple=smoothstep(.078,.132,p.x)*smoothstep(-.018,.12,p.y);
		float fissure=abs(m.g+.15*f.r-.545);
		float veins=1.-smoothstep(.001,.013,fissure);
		float skin=clamp(.24+.54*m.x+.29*f.g+.16*m.b,.06,1.);
		col=mix(vec3(.108,.047,.034),tint,skin);
		col*=.36+.66*smoothstep(.27,.68,m.r+.15*f.g);
		col=mix(col,vec3(.048,.014,.006),veins*(.18+.46*temple));
		float seam=mask.x+.087*sin(mask.y*6.2)+.066+.003*sin(145.*mask.y)+.004*f.g;
		float scar=abs(seam);
		float stitch=(1.-smoothstep(.003,.011,scar))*(1.-smoothstep(.0004,.0016,abs(fract((mask.y-.65*seam)*51.)-.5)/51.));
		col=mix(col,vec3(.044,.008,.004),front*max(stitch,.91*(1.-smoothstep(.0007,.003,scar))));
		float stain=1.-smoothstep(.86,1.64,mouth+m.g*.11);
		stain+=smoothstep(.048,.108,-p.y)*.71*(1.-smoothstep(.052,.09,p.x))*(1.-smoothstep(.127,.212,-p.y));
		col=mix(col,vec3(.029,.002,.001),front*clamp(streak+.86*(1.-smoothstep(.73,1.94,e))+stain,0.,1.));
		col=mix(col,vec3(.003,.002,.003),front*(1.-smoothstep(.78,1.25,e+m.g*.21)));
		float wound=exp(-pow(scar*202.,2.));
		col*=1.-.49*front*wound;
		float brow_crease=length(vec2((p.x-.066)/.065,(p.y-.086-p.x*.18)/.013));
		col*=1.-.43*front*exp(-brow_crease*brow_crease);
		rough=mix(.63,.24,clamp(streak+stain+stitch+wound,0.,1.));
		vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		NORMAL=normalize(mix(NORMAL,n*sign(dot(n,NORMAL)),.92));
	} else if(mode==1){
		col*=.23+.72*smoothstep(.17,.79,m.r+.07*f.g);
		col=mix(col,vec3(.055,.003,.001),.39*smoothstep(.51,.68,m.g+.2*f.r));
		rough=.46;
	} else if(mode==2){
		col*=.54+.81*m.r;
		rough=.21;
	} else if(mode==3){
		col*=.55+.58*smoothstep(.07,.55,UV.y+.16*f.r);
		rough=.29;
	} else if(mode==4){
		col*=.34+.87*f.r;
		rough=.32;
	} else if(mode>=6){
		rough=.17;
		col*=.18+.85*f.r;
	} else {
		col*=.11+.17*f.r;
		rough=.98;
	}
	ALBEDO=col;
	ROUGHNESS=clamp(rough+.13*(f.g-.5),.09,1.);
	SPECULAR=mode==5 ? .0 : .32;
	NORMAL=normalize(NORMAL+vec3(f.rg-.5,0.)*(mode<=1 ? .23 : .09));
}
