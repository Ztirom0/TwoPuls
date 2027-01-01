shader_type spatial;
// Casting edges expose bright iron under layers of industrial enamel.
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
uniform vec3 tint:source_color;
uniform bool lacquer=true;
varying vec3 local;
varying vec3 axial;
varying vec3 extent;
void vertex(){
	local=VERTEX;
	axial=abs(NORMAL);
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	vec3 p=local*extent;
	vec2 uv=axial.y>.64?p.xz:(axial.x>axial.z?p.zy:p.xy);
	vec3 m=texture(flecks,uv*.62+vec2(.27,.57)).rgb;
	vec3 f=texture(flecks,uv*4.28).rgb;
	float flow=texture(flecks,uv*vec2(.92,.132)).b;
	float dents=.4*m.r+.3*f.g+.3*flow;
	vec3 edge=max(2.*abs(local)-axial,vec3(0.));
	float scuff=smoothstep(.86,1.08,max(max(edge.x,edge.y),edge.z)+.37*(f.r-.32));
	float rust=smoothstep(.55,.74,dents+.13*m.b);
	float chip=smoothstep(.67,.75,dents+scuff*.41);
	vec3 exposed=mix(vec3(.29,.32,.34),vec3(.113,.034,.006),rust);
	ALBEDO=mix(tint*(.48+.85*m.g+.22*f.r),exposed,chip);
	METALLIC=mix(lacquer?.24:.72,.91,chip)*(1.-.7*rust);
	ROUGHNESS=.23+.38*rust+.18*f.b;
	CLEARCOAT= (lacquer?.57:.04)*(1.-chip);
	CLEARCOAT_ROUGHNESS=.29;
}
