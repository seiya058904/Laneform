shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform float web_albedo_gain = 1.0;
varying vec3 w;
void vertex(){
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	vec3 col = COLOR.rgb * web_albedo_gain;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float is_paint = step(0.5, COLOR.a);
	ALBEDO = col;
	NORMAL = n;
	ROUGHNESS = mix(UV.x, min(UV.x, 0.21), is_paint);
	METALLIC = mix(UV.y, max(UV.y, 0.15), is_paint);
	SPECULAR = mix(0.46, 0.62, is_paint);
	CLEARCOAT = COLOR.a * 0.88;
	CLEARCOAT_ROUGHNESS = 0.075;
	AO = daylight(w);
}
