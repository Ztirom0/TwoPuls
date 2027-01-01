shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flecks:filter_linear_mipmap,repeat_enable;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(TIME*1.52+wp.x*.74+wp.z*.26)+.45*sin(TIME*2.7+wp.z*.57);
	wp.x+=wind*.075*UV.x;
	wp.y+=.038*wind*UV.x;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.);
}
void fragment(){
	float u=UV.x;
	float v=abs(UV.y*2.-1.);
	vec3 grit=texture(flecks,wp.xz*1.45).rgb;
	float vein=fract(23.*u-3.28*v+.093*grit.b+.07*sin(33.*v+u*7.));
	float side=1.-abs(vein*2.-1.);
	float tips=fract(v*24.+side*2.6);
	float outline=.86-.74*smoothstep(.57,1.02,u)+.14*sin(42.*u)+.15*(grit.g-.5);
	float spine=1.-smoothstep(.019,.053,v);
	float barb=fract(v*23.-1.8*side+grit.r*.21);
	float twig=side+.53*barb-.17*grit.r;
	float leaf=step(v,outline)*step(v*.54+.24*grit.g+.14*tips+.22,twig);
	float far_mix=smoothstep(8.,30.,length(VERTEX));
	float a=max(spine,mix(leaf,step(v,.69*outline),far_mix));
	ALPHA=a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	vec3 needle=mix(vec3(.006,.021,.016),vec3(.055,.122,.066),grit.r)*(.62+.52*u+.21*side);
	ALBEDO=mix(needle,vec3(.039,.025,.014),spine)*COLOR.r;
	ROUGHNESS=.57;
	BACKLIGHT=needle*.51;
	if(!FRONT_FACING)NORMAL=-NORMAL;
}
