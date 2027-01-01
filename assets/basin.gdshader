shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D flecks: repeat_enable, filter_linear_mipmap;
uniform float time_s;
uniform vec2 hull;
uniform vec2 heading;
uniform vec2 source;
uniform float stride;
uniform float wake;
uniform float flood;
uniform float alarm;
varying vec3 world;
varying float foam;
varying float crests;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec2 d = p.xz - hull;
	float f = dot(d,heading);
	float x = abs(dot(d,vec2(heading.y,-heading.x)));
	float trail = max(0.,-f);
	float beam = x - .76 - .28 * trail;
	float attack = length(p.xz-source);
	float rim = abs(attack-(.42+1.6*fract(time_s*.78)));
	float ripples = sin(attack*10.-time_s*12.)*exp(-attack*.68)*wake;
	float white = exp(-abs(beam)*5.-trail*.28) * (1.-smoothstep(-.2,1.3,f))*stride;
	float surge = sin(p.z*1.7-time_s*2.7 + .31*p.x)+.58*cos(2.28*p.x+time_s*2.1-p.z*.7);
	float waves = sin(2.7*p.x+3.1*p.z+time_s*1.4);
	foam = white+exp(-rim*7.)*wake*.92 + max(0.,ripples)*.83;
	crests = surge*.24 + .42;
	VERTEX.y += .022*surge+.008*waves + white*.077 + ripples*.32 + flood*.11*waves;
	world = p;
}
void fragment() {
	vec2 uv = world.xz;
	vec2 a = texture(flecks,uv*vec2(.064,.102)+vec2(.001,.036)*time_s).rg;
	vec2 b = texture(flecks,vec2(uv.x-uv.y,uv.y+uv.x)*vec2(.145,.195)-vec2(.016,.047)*time_s).gb;
	float grit = texture(flecks,uv*.43+vec2(.025,-.091)*time_s).r;
	vec2 ripple = (a-.5)*.24 + (b-.5)*.11;
	ripple += vec2(cos(uv.x*2.28+time_s*2.1-uv.y*.7),sin(uv.y*1.7-time_s*2.7+.31*uv.x))*.039;
	NORMAL_MAP = vec3(.5+ripple*(1.+flood+foam),1.);
	float bubbles = smoothstep(.25,1.13,foam + (grit-.5)*.9+flood*.29);
	vec3 black = mix(vec3(.006,.026,.027),vec3(.017,.068,.071),clamp(crests,0.,1.));
	ALBEDO = mix(black,vec3(.34,.48,.45),bubbles);
	ROUGHNESS = clamp(.13 + .093*grit + .4*bubbles + .08*flood,0.,1.);
	METALLIC = .32;
	SPECULAR = .89;
	float edge = smoothstep(13.,23.,abs(uv.x))*(.2+.65*a.g);
	EMISSION = vec3(.0025,.009,.012)*(.3+crests) + vec3(.01,.023,.029)*edge + vec3(.11,.18,.17)*bubbles;
	EMISSION += vec3(.13,.006,.003)*alarm*exp(-abs(uv.x-hull.x)*.69)*smoothstep(.41,.9,b.g);
}
