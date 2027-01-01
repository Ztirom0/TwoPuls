shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flecks:filter_linear_mipmap_anisotropic, repeat_enable;
uniform int surface=0;
uniform vec3 tint:source_color;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=MODEL_NORMAL_MATRIX*NORMAL;
	if (surface==2){
		world_p.x+=sin(world_p.z*.42+TIME*1.9+world_p.x*.7)*(.075+.03*sin(TIME*3.1))*COLOR.a;
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world_p,1.);
	} else {
		POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	}
}
void fragment(){
	vec3 n=abs(world_n);
	vec2 uv=world_p.xz;
	if (surface==1 || surface==3) {
		uv=n.x>n.z?world_p.zy:world_p.xy;
		if (surface==1) uv*=vec2(2.2,.25);
	}
	vec3 grain=texture(flecks,uv*.84).rgb;
	vec3 area=texture(flecks,uv*.135).rgb;
	vec3 detail=texture(flecks,uv*4.5).rgb;
	vec3 base=tint;
	vec2 micro=vec2(0.);
	float wet=0.;
	float gloss=.76;
	if (surface==0) {
		float dirt=1.-smoothstep(1.04,2.38,abs(UV.x)+.64*(grain.r-.5)+.78*(area.b-.5));
		base=mix(vec3(.045,.054,.021),vec3(.126,.079,.049),dirt);
		float rut=1.-smoothstep(.085,.24,abs(abs(UV.x)-.82)+.13*(grain.b-.5));
		float puddle=smoothstep(.55,.74,area.r*.36+grain.b*.6+.29*rut+.04*detail.g)*dirt;
		base=mix(base,vec3(.026,.036,.042),puddle);
		wet=smoothstep(.09,.89,puddle);
		base=mix(base,vec3(.016,.022,.021),rut*.37);
		float tread=1.-smoothstep(.08,.38,abs(fract(UV.y*5.7+abs(UV.x)*2.6)-.5));
		base*=1.-rut*tread*.16;
		vec2 cell=world_p.xz*3.;
		vec2 jitter=texture(flecks,floor(cell)*.021).rg;
		float phase=fract(TIME*1.13+jitter.x*83.);
		vec2 off=fract(cell)-.5-(jitter-.5)*.49;
		float ring=sin((length(off)-phase*.42)*100.)*(1.-smoothstep(.0,.076,abs(length(off)-phase*.42)))*(1.-phase);
		micro+=normalize(off+.0001)*wet*.12*ring;
		micro+=(grain.gr-.5)*(.35-.32*wet);
		gloss=mix(.66,.043,wet);
		base+=smoothstep(.61,.74,grain.r)*vec3(.04,.06,.021)*(1.-dirt);
	} else if (surface==1) {
		vec3 bark=texture(flecks,uv*vec2(3.44,.43)+.055*area.rg).rgb;
		float ridge=smoothstep(.36,.6,bark.r+.21*(grain.g-.5));
		base*=.15+grain.r*.74+ridge*.63+detail.g*.39;
		micro+=(bark.rg-.5)*.43;
		gloss=.55+.23*ridge;
		base=mix(base,vec3(.07,.103,.042),smoothstep(.52,.85,area.b)*.71);
	} else if (surface==2) {
		base*=COLOR.rgb*(.54+.8*grain.g);
	} else if (surface==3){
		float row=floor(uv.y*4.);
		vec2 block=fract(vec2(uv.x*1.87+mod(row,2.)*.5,uv.y*4.));
		float mortar=max(1.-smoothstep(.019,.052,block.x),1.-smoothstep(.03,.08,block.y));
		base=mix(tint*(.27+grain.r*1.18),vec3(.23,.222,.187),mortar*.47);
		base*=.38+area.r;
	}
	ALBEDO=base*(.32+.57*grain.g+.43*detail.r+.35*area.b);
	ROUGHNESS=gloss;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(micro.x,.0,micro.y,0.)).xyz+vec3(detail.rg-.5,grain.r-.5)*(.13+.28*gloss)*(1.-wet));
	SPECULAR=.44+.28*wet;
}
