shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D reflected : source_color, filter_linear, repeat_disable;
uniform float curvature = 0.055;
void fragment(){
	vec2 q = vec2(1.0 - UV.x, UV.y) * 2.0 - 1.0;
	vec2 coord = 0.5 + 0.5 * q * (1.0 - curvature * dot(q, q));
	vec3 col = texture(reflected, coord).rgb;
	// Subtle automotive mirror glass edge vignette & realistic silver-blue anti-glare coat
	float edge = smoothstep(0.86, 1.04, max(abs(q.x), abs(q.y)));
	col = col * vec3(0.86, 0.90, 0.93) * (1.0 - 0.34 * edge) + vec3(0.012);
	ALBEDO = col;
}
