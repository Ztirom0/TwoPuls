shader_type spatial;
uniform sampler2D flecks:filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_p;
varying vec3 face;
void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 v=abs(face);
	vec2 p=v.y>.6?world_p.xz:(v.z>v.x?world_p.xy:world_p.zy);
	vec3 clay=texture(flecks,p*.71).rgb;
	vec3 sand=texture(flecks,p*4.3).rgb;
	float vein=sin(world_p.y*67.+world_p.x*12.+world_p.z*8.+clay.r*12.);
	float moss=smoothstep(.22,.74,.38*clay.b+.22*sand.r+face.y*.44);
	vec3 rock=mix(vec3(.026,.023,.019),vec3(.113,.122,.119),clay.r*.35+sand.b*.53+vein*.11);
	ALBEDO=mix(rock,vec3(.059,.071,.029)*(.19+.89*sand.g),moss)*(.41+.84*clay.r);
	NORMAL=normalize(NORMAL+.28*(sand.rgb-.5));
	ROUGHNESS=.42+.41*moss;
}
