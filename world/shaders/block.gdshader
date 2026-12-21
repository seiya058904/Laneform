shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
varying vec3 centre;
varying vec3 world_p;
void vertex(){
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	centre = world_p;
}
void fragment(){
	vec2 size = vec2(length(dFdx(UV)), length(dFdy(UV)));
	float a = smoothstep(0.018, 0.55, max(size.x, size.y));
	vec2 field = fract(UV);
	vec2 f = abs(field - 0.5);
	float seed = grain_hash(floor(UV) + floor(centre.xz * 0.012));
	float bld_seed = grain_hash(floor(centre.xz * 0.035));
	float width = 0.28 + 0.055 * seed;
	float opening = 1.0 - smoothstep(0.225, 0.26, max(f.x * 0.25 / width, f.y));
	float center = 1.0 - smoothstep(0.016, 0.030, f.x);
	float ledge = smoothstep(0.43, 0.49, f.y);
	// Subtle ground-to-top architectural gradient, floor band ledges & darker reflective windows
	float h_grad = clamp(world_p.y * 0.018, 0.0, 0.16);
	vec3 glass = vec3(0.035, 0.062, 0.095) * (0.60 + seed * 0.95) + vec3(0.06, 0.075, 0.09) * step(0.86, seed);
	vec3 base_tint = mix(vec3(0.88, 0.87, 0.85), vec3(0.96, 0.90, 0.84), bld_seed);
	vec3 fabric = COLOR.rgb * base_tint * (0.76 + h_grad - 0.22 * ledge);
	vec3 color = mix(fabric, glass, opening * (1.0 - 0.52 * center));
	ALBEDO = mix(color, mix(fabric, vec3(0.06, 0.075, 0.10), 0.28), a);
	ROUGHNESS = mix(0.80, 0.22, opening * (1.0 - a));
	METALLIC = opening * 0.24;
	SPECULAR = mix(0.32, 0.62, opening * (1.0 - a));
	AO = mix(0.76, 0.90, clamp(world_p.y * 0.08, 0.0, 1.0));
}
