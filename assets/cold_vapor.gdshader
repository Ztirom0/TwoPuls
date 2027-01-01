shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform vec3 fog : source_color;
uniform float flow=.17;
void fragment(){
	vec2 p=UV*2.-1.;
	float fade=pow(max(0.,1.-dot(p,p)),1.6);
	float a=texture(pat,UV*vec2(.33,.24)+vec2(TIME*.028,TIME*.013)).g;
	float b=texture(pat,UV*vec2(.47,.35)+vec2(-TIME*.053,.081)).r;
	ALBEDO=fog;
	ALPHA=flow*fade*smoothstep(.23,.77,.62*a+.38*b)*smoothstep(.26,1.8,-VERTEX.z);
}
