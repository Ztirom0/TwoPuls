shader_type spatial;
uniform sampler2D flecks:filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local;
varying vec3 plane;
void vertex() {
	local = VERTEX;
	plane = NORMAL;
}

// Coordinates stay with the suspended parcel as the conveyor moves.
// Red oxide accumulates at the hem. The blue channel in the field
// supplies finer fibres than the blotches used for damp patches.
void fragment() {
	vec3 axis=abs(plane);
	vec2 uv=axis.y>.73 ? local.xz : (axis.z>axis.x ? local.xy : local.zy);
	vec3 grain=texture(flecks,uv*2.7).rgb;
	vec3 damage=texture(flecks,uv*vec2(1.7,.58)).rgb;
	float dirt=smoothstep(.43,.73,.31*grain.r+.49*damage.r+.2*damage.g);
	float weave=texture(flecks,uv*vec2(4.,11.)).g;
	float damp=smoothstep(.47,.67,damage.b*.47+.4*grain.b+.13*weave);
	float metal=step(.8,COLOR.a);
	float cloth=1.-step(.4,COLOR.a);
	vec3 c=COLOR.rgb*COLOR.rgb;
	c*=.47+.28*grain.g+.43*damage.r+.29*weave;
	c=mix(c,c*vec3(.39,.18,.09),.78*dirt);
	ALBEDO=c*(1.-damp*.22);
	ROUGHNESS=.57+.22*cloth-.24*metal-.22*damp;
	METALLIC=metal*.66;
	RIM=.13*cloth;
	RIM_TINT=.68;
}
