shader_type spatial;
render_mode cull_back;
uniform sampler2D grain_map: filter_linear_mipmap,repeat_enable;
uniform vec3 dye:source_color;
uniform float worn=0.25;
uniform float gloss=0.5;
uniform float glow=0.;
varying vec3 local;
varying vec3 local_normal;
void vertex(){
	local=VERTEX;
	local_normal=NORMAL;
}
void fragment(){
	vec3 w=abs(local_normal);
	vec2 uv=(w.y>w.x && w.y>w.z)?local.xz:((w.z>w.x)?local.xy:local.zy);
	vec3 leather=texture(grain_map,uv*11.).rgb;
	vec3 grit=texture(grain_map,uv*1.35).rgb;
	float dirt=smoothstep(.35,.78,grit.r*.72+.28*leather.r);
	float scuff=smoothstep(.62,.85,grit.g*.45+.55*leather.g);
	float weave=sin(uv.x*3900.)*sin(uv.y*4200.);
	vec3 base=dye*(.58+.62*leather.g+.31*grit.b+.05*weave)*(1.-dirt*.69);
	ALBEDO=mix(base,vec3(.39,.31,.23),worn*scuff);
	ROUGHNESS=clamp(gloss+.19*leather.g+.14*dirt,.25,.96);
	NORMAL=normalize(NORMAL+vec3(leather.rg-.5,0)*.225);
	EMISSION=glow*dye+ALBEDO*.08;
}
