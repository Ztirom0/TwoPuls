shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
uniform vec3 tint:source_color=vec3(.29,.42,.49);
uniform float density=.20;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=(wp.xy+wp.zy*.37)*vec2(.082,.27);
	vec3 m=texture(flecks,uv+vec2(TIME*.019,0.)).rgb;
	float n=texture(flecks,uv*2.9+m.rg*.07-vec2(TIME*.008,TIME*.013)).g;
	float fade=smoothstep(1.7,6.,length(VERTEX))*(1.-smoothstep(24.,54.,length(VERTEX)));
	float mask=1.-smoothstep(.05,1.,length((UV-.5)*2.));
	ALBEDO=tint;
	ALPHA=density*mask*smoothstep(.22,.72,m.r*.61+n*.39)*fade;
}
