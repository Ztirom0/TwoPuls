shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field_tex : repeat_enable, filter_linear_mipmap;
varying vec3 surface;
void vertex(){
	surface = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.029*sin(surface.z*3.+TIME*2.7)+.016*cos(surface.x*6.-TIME*3.);
}
void fragment(){
	vec2 p=surface.xz;
	vec2 wind=vec2(.02,.07)*TIME;
	vec2 a=texture(field_tex,p*vec2(.08,.27)+wind).rg;
	vec2 b=texture(field_tex,p.yx*vec2(.12,.06)-wind*.6+a*.04).gr;
	vec2 n=(a+b-vec2(1.))*.28;
	float crest=smoothstep(.57,.85,a.r*b.r);
	ALBEDO=mix(vec3(.008,.047,.061),vec3(.21,.41,.38),crest);
	ROUGHNESS=.12+.26*b.x;
	METALLIC=.34;
	NORMAL=normalize(NORMAL + (VIEW_MATRIX*vec4(n.x,0.,n.y,0.)).xyz);
}
