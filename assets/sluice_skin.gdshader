shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D flecks : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float damp = .65;
uniform bool organic = false;
varying vec3 point;
varying vec3 weights;

void vertex() {
	point = VERTEX;
	weights = pow(abs(NORMAL), vec3(3.0));
}
void fragment() {
	vec3 w = weights / max(.0001, dot(weights,vec3(1.0)));
	vec3 p = point*(organic ? 3.1 : 6.0);
	vec3 grain = texture(flecks,p.yz).rgb*w.x + texture(flecks,p.zx).rgb*w.y + texture(flecks,p.xy).rgb*w.z;
	float ridges = smoothstep(.49,.67,grain.r*.56+grain.b*.44);
	float pores = smoothstep(.55,.65,grain.g);
	float web = abs(cos(p.x*21.+p.y*7.+5.*grain.b+p.z*10.));
	float wet = damp*(.7+grain.g*.48);
	vec3 albedo = tint*(.63+.8*grain.g+.33*ridges);
	if (organic) {
		albedo *= 1.-.39*pores;
		albedo = mix(albedo,vec3(.096,.021,.015),.49*smoothstep(.86,.95,web)*ridges);
	}
	ALBEDO = albedo;
	ROUGHNESS = clamp(.91-wet+.16*(grain.r-.5),.113,1.);
	METALLIC = wet*.13;
	SPECULAR = .38+wet*.27;
	NORMAL = normalize(NORMAL+(grain-.5)*(organic ? .33 : .19));
}
