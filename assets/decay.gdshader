shader_type spatial;

uniform sampler2D field_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color;
uniform int kind = 0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
}

float groove(float x, float r) {
	float d = abs(fract(x+.5)-.5);
	return 1. - smoothstep(r,r+max(.001,fwidth(x)),d);
}

void fragment() {
	vec3 axis=abs(normalize(wn));
	vec2 p = axis.y>.65 ? wp.xz : (axis.x>axis.z ? wp.zy : wp.xy);
	vec3 m = texture(field_tex,p*.24).rgb;
	vec3 f = texture(field_tex,p*1.35).rgb;
	float rust = smoothstep(.49,.74,.62*m.r + .22*f.g + .16*m.b);
	float grain = m.g*.41+f.g*.33+f.r*.26;
	float stain = texture(field_tex,p*vec2(.57,.042)).r;
	float dirt = smoothstep(.44,.8,.56*m.b+.3*stain+.14*f.r);
	vec3 col = paint * (.26+.62*m.r+.75*grain);
	float bump = grain*.052;
	ROUGHNESS = .78;
	METALLIC = .05;
	if (kind==0) { // Cast concrete, painted water line and seams between pours
		float height = wp.y + .012*(grain-.5);
		float seams = max(groove((p.x+.01*(f.r-.5))/2.,.002),groove(p.y/1.75,.002));
		vec2 bolts = vec2(fract(p.x/2.+.5),fract(p.y/1.75+.5));
		float hole = 1.-smoothstep(.007,.017,length(abs(bolts-.5)-vec2(.1,.12)));
		float band = step(height,1.3)+step(1.38,height)*step(height,1.45);
		col=mix(col,vec3(.039,.099,.098)*(.55+grain),band*(1.-smoothstep(.65,.76,m.r*.68+.32*f.g)));
		col=mix(col,vec3(.066,.043,.024),dirt*.78);
		col*= (1.-.6*seams)*(1.-.85*hole)*(.25+.75*smoothstep(0.,.65,wp.y))*(1.-.68*smoothstep(2.92,3.54,wp.y));
		col*=.49+.72*stain+.24*f.g;
		bump+=seams*.045+hole*.12;
		ROUGHNESS=.42+grain*.46-.27*dirt;
	} else if (kind==1) { // Oil and standing water
		float seam=max(groove(p.x,.005),groove(p.y,.005));
		float water=smoothstep(.43,.58,.6*m.b+.29*m.r+.11*f.r);
		float stripe=step(abs(abs(mod(p.x+2.,4.)-2.)-1.42),.038)*step(.45,grain*.4+.6*m.r);
		col=mix(col,vec3(.68,.4,.125),stripe);
		col*=(1.-seam*.67)*(1.-water*.55);
		ROUGHNESS=mix(.63,.13,water);
		METALLIC=.19;
		bump=(bump*.66+seam*.026)*(1.-water*.91);
	} else if (kind==2) {
		col=mix(col,vec3(.18,.059,.025)*(.28+grain),rust*.98);
		ROUGHNESS=.28+.38*rust+.18*grain;
		METALLIC=.64;
		bump*=.4;
	} else if (kind==3) {
		float cut = step(.49,fract((p.x+p.y*.66)*2.8));
		col=mix(vec3(.026),vec3(.8,.33,.041),cut)*(.45+grain)*(1.-.8*rust);
		bump*=.2;
	} else {
		col*=.52+.5*grain;
		bump*=.19;
		ROUGHNESS=.5;
	}
	ALBEDO=col;
	vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
	vec3 ra=cross(b,NORMAL), rb=cross(NORMAL,a);
	float det=dot(a,ra);
	NORMAL=normalize(max(abs(det),.0000001)*NORMAL + sign(det)*(.19*dFdx(bump)*ra+.19*dFdy(bump)*rb));
}
