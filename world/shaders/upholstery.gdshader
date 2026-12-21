shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float amount = 0.22;
uniform float size = 0.14;
uniform float sheen = 0.22;
uniform float rough = 0.76;
varying vec3 object_p;
varying vec3 object_n;
varying vec3 w;
void vertex(){
	object_p = VERTEX;
	object_n = NORMAL;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	vec3 a = abs(object_n);
	vec2 uv = (a.x > max(a.y, a.z) ? object_p.zy : a.y > a.z ? object_p.xz : object_p.xy) / size;
	vec3 m = texture(pattern, uv).rgb;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = relief(n, VERTEX, uv, 2.0 * m.rg - 1.0, amount);

	// Analytic cabin interior ambient occlusion in vehicle body space (+X nose, +Y up, +Z right):
	// prevents sky ambient from leaking through the solid steel roof onto the charcoal VA3 dashboard!
	float win_top = smoothstep(0.68, 1.08, object_p.y);
	float near_glass_x = smoothstep(0.18, 0.92, object_p.x);
	float near_side = smoothstep(0.38, 0.72, abs(object_p.z));
	float footwell = smoothstep(0.28, 0.72, object_p.y);
	// Recessed instrument binnacle & under-dash hood shadow
	float in_binnacle = smoothstep(0.56, 0.67, object_p.x) * (1.0 - smoothstep(0.95, 1.02, object_p.y)) * (1.0 - smoothstep(0.14, 0.22, abs(object_p.z + 0.361)));
	float under_dash = (1.0 - smoothstep(0.55, 0.76, object_p.y)) * smoothstep(0.20, 0.65, object_p.x);
	// Headliner / A-pillars (brighter pale fabric) get softer self-occlusion; dark dash/leather gets rich depth
	float is_light_trim = smoothstep(0.25, 0.45, dot(COLOR.rgb, vec3(0.33)));
	float sky_reach = mix(0.24, 0.78, max(near_glass_x * win_top, near_side * win_top * 0.72)) * mix(0.38, 1.0, footwell);
	float cabin_ao = mix(sky_reach, mix(0.68, 0.96, win_top), is_light_trim);
	cabin_ao *= (1.0 - 0.52 * in_binnacle) * (1.0 - 0.45 * under_dash);

	// Deepen cool-grey sky wash on dark automotive vinyl/leather so dash reads authentic charcoal-black
	vec3 col = COLOR.rgb * (0.84 + 0.28 * m.b);
	col = mix(col * vec3(0.62, 0.61, 0.60), col * vec3(0.96, 0.95, 0.93), is_light_trim);

	ALBEDO = col;
	SPECULAR = mix(sheen * 1.18, sheen * 0.7, is_light_trim);
	ROUGHNESS = clamp(rough + 0.14 * (0.5 - m.b), 0.36, 0.98);
	AO = clamp(daylight(w) * cabin_ao, 0.08, 1.0);
	AO_LIGHT_AFFECT = 0.65;
}
