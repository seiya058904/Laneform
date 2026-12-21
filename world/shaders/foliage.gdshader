shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/tone.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float scale_wind = 0.026;
uniform bool is_tuft = false;
varying vec3 world_p;
void vertex(){
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_p = p;
	float phase = dot(p.xz, vec2(0.271, 0.216)) + TIME * 1.65;
	float gust = sin(phase) + 0.38 * sin(2.1 * phase + 0.641 * p.y);
	float waviness = gust + 0.15 * sin(4.6 * TIME + p.z * 5.9 + p.y * 8.2 + p.x * 5.9);
	float spring = 1.0 - fract(UV.y * 1.998 + 0.001);
	vec3 sway = (VIEW_MATRIX * vec4(vec3(0.89, 0.08, 0.44) * waviness * scale_wind * (0.50 + 0.46 * spring), 0.0)).xyz;
	VERTEX += transpose(mat3(MODELVIEW_MATRIX)) * sway / max(vec3(0.003), vec3(
		dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz),
		dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz),
		dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)
	));
}
void fragment(){
	vec4 leaf = texture(atlas, UV, -0.25);
	float level = log2(max(1.0, max(length(dFdx(UV) * vec2(3072.0, 2048.0)), length(dFdy(UV) * vec2(3072.0, 2048.0)))));
	float coverage = mix(0.50, 0.32, smoothstep(2.0, 6.2, level));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = is_tuft ? mix(0.60, 0.42, smoothstep(1.5, 5.5, level)) : coverage;
	vec3 n = normalize(NORMAL);
	NORMAL = is_tuft ? normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.76)) : normalize(n + vec3(0.0, 0.0, 0.095));
	// Organic macro color variation so avenue trees never read as identical copies
	float var_n = variability(world_p.xz * 0.045);
	vec3 c = leaf.rgb * COLOR.rgb;
	if (is_tuft) {
		c = mix(c, vec3(0.16, 0.24, 0.10), 0.36) * mix(0.88, 1.12, var_n);
	} else {
		vec3 warm_shift = mix(vec3(0.94, 0.99, 0.90), vec3(1.07, 1.02, 0.88), var_n);
		c *= warm_shift;
	}
	ALBEDO = c;
	// Warm sunlit foliage translucency
	BACKLIGHT = c * (is_tuft ? vec3(0.14, 0.18, 0.08) : vec3(0.32, 0.38, 0.16));
	ROUGHNESS = is_tuft ? 0.90 : 0.72;
	SPECULAR = is_tuft ? 0.08 : 0.22;
}
