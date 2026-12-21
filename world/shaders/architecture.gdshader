shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/access.gdshaderinc"
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D properties : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind;
uniform float metres;
varying vec3 w;
varying vec3 world_n;
void vertex(){
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 an = abs(world_n);
	vec2 planar = an.y > max(an.x, an.z) ? w.xz : vec2(an.x > an.z ? w.z : w.x, -w.y);
	vec2 tex = planar / metres;
	vec3 c = texture(base_map, tex).rgb;
	vec3 pbr = texture(properties, tex).rgb;
	vec2 n = texture(detail_map, tex).rg * 2.0 - 1.0;
	float dirt = variability(vec2(w.x + w.z, w.y * 0.28) * 0.47);
	vec3 rays = sky_visibility(w.xz);
	float dl = daylight(w);
	float shade = dl * mix(1.0, rays.g * mix(1.0, rays.b, 0.52), 0.74 * (1.0 - smoothstep(0.14, 4.8, w.y)));
	float intensity = 0.44;
	float gray = dot(c, vec3(0.30, 0.55, 0.15));
	vec3 emissive = vec3(0.0);

	if (kind == 0) {
		// Precast concrete (bridge abutments, retaining walls & railway box culvert)
		c = mix(vec3(gray), c, 0.24);
		vec3 broad = texture(base_map, tex * vec2(-0.433, 0.716) + vec2(0.147, 0.39)).rgb;
		float stain = dot(broad, vec3(0.31, 0.51, 0.18));
		// Vertical rainwater seepage streaks & horizontal pour-lift banding on vertical walls
		float wall_vert = 1.0 - an.y;
		float streak_n = variability(vec2(planar.x * 1.45, planar.y * 0.11));
		float streaks = smoothstep(0.56, 0.88, streak_n) * wall_vert;
		float panel_joint = 1.0 - smoothstep(0.015, 0.045, abs(fract(planar.x * 0.25) - 0.5));
		float splash = 1.0 - smoothstep(-6.9, -4.8, w.y);
		float in_trench = step(520.0, w.x) * step(w.x, 1030.0);
		float base_damp = 1.0 - 0.24 * splash * in_trench;
		c = mix(vec3(0.79), c * 1.28, 0.15 + 0.20 * smoothstep(0.42, 0.82, dirt)) * (0.85 + dirt * 0.085 + 0.18 * stain);
		c *= base_damp * (1.0 - 0.16 * streaks) * (1.0 - 0.14 * panel_joint * wall_vert);
		pbr.g = mix(pbr.g, 0.62, splash * in_trench * 0.45);
		// Warm subtle luminaire bounce on concrete tunnel walls
		float tunnel_mask = clamp((1.0 - dl) * 1.4, 0.0, 1.0);
		if (tunnel_mask > 0.02) {
			float pool = 0.5 + 0.5 * sin(w.x * 0.665 + 0.4);
			emissive = vec3(0.042, 0.036, 0.026) * tunnel_mask * (0.3 + 0.7 * pow(pool, 2.0));
		}
		intensity = 0.50;
	} else if (kind == 1) {
		// Concrete curbs with crisp block joints and road-gutter contact grime
		float joint = min(abs(fract(planar.x * 0.98) - 0.5), 0.5);
		float gap = 1.0 - smoothstep(0.002, 0.008 + fwidth(planar.x) * 0.4, joint);
		c = vec3(0.55 + gray * 0.60 - gap * (1.0 - smoothstep(0.0, 0.17, fwidth(planar.x))) * 0.34);
	} else if (kind == 2) {
		// Building render / architectural stucco with subtle horizontal floor & ground-splash weathering
		float ground_stain = (1.0 - smoothstep(-0.2, 1.1, w.y)) * (1.0 - an.y);
		c = vec3(0.835 + gray * 0.24) * (0.91 + 0.10 * dirt) * (1.0 - 0.14 * ground_stain);
		intensity = 0.20;
	} else if (kind == 3) {
		// Tree bark
		c *= 1.38;
		intensity = 0.96;
	} else {
		c = mix(vec3(gray), c, 0.14) * 1.32;
	}
	NORMAL = relief(NORMAL, VERTEX, tex, n, intensity);
	ALBEDO = c * COLOR.rgb;
	EMISSION = emissive;
	AO = shade * pbr.r;
	AO_LIGHT_AFFECT = 0.28;
	ROUGHNESS = clamp(pbr.g, 0.50, 0.96);
	SPECULAR = 0.33;
}
