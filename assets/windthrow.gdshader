shader_type spatial;
// Grain follows the trunk through its fall. Use the local axis instead
// of projecting vertical ridges from the standing forest material.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 axial;
void vertex() {
	axial = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment() {
	vec2 uv = vec2(axial.x + axial.z * .72, axial.y);
	vec3 stain = texture(grain, uv * vec2(.93,.51)).rgb;
	vec3 grain1 = texture(grain, uv * vec2(5.1,.35) + .061*stain.gr).rgb;
	vec3 fine = texture(grain, uv * vec2(16.1,2.1)).rgb;
	float scale = smoothstep(.27,.61,grain1.r+.25*(stain.b-.5));
	vec3 col = tint * (.22+.91*scale+.66*fine.g+.25*stain.b);
	ALBEDO = mix(col,vec3(.076,.107,.041),smoothstep(.59,.87,stain.r)*.63);
	ROUGHNESS = .31+.43*scale;
	NORMAL=normalize(NORMAL + (grain1.rgb-.5)*.49+(fine.rgb-.5)*.26);
}
