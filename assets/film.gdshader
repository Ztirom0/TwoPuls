shader_type canvas_item;
render_mode unshaded;
uniform float danger = 0.;
uniform float flash = 0.;
uniform float noise_amount = .047;
uniform float darken = 0.;
void fragment() {
	vec2 p = UV*2.-1.;
	float v=dot(p,p);
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715)) + fract(TIME*9.15)));
	float a=.05+smoothstep(.25,2.,v)*.82;
	vec3 col=mix(vec3(.002,.006,.009),vec3(.54,.022,.005),danger*smoothstep(.45,2.,v));
	a+=danger*.08;
	col+=vec3(grain)*noise_amount/max(.1,a);
	col=mix(col,vec3(.82,.94,1.),flash);
	COLOR=vec4(col,clamp(a+flash+darken,0.,1.));
}
