shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/access.gdshaderinc"
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D properties : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind;
uniform float metres;
uniform float field_gain = 1.0;
uniform float field_desat = 0.0;
varying vec3 w;
void vertex(){
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment(){
	vec2 coord = UV / metres;
	vec2 freq = w.xz * vec2(0.085, 0.16);
	float patch_n = variability(freq);
	float mid_scale = variability(w.xz * 0.036 + vec2(3.1, 7.4));
	float long_scale = variability(w.xz * 0.014);
	vec3 occlusion = sky_visibility(w.xz);
	float dl = daylight(w);
	float ao = dl * occlusion.r;
	vec3 a = texture(base_map, coord).rgb;
	vec3 pbr = texture(properties, coord).rgb;
	vec2 n = texture(detail_map, coord).rg * 2.0 - 1.0;
	float height = 0.72;
	float spec = 0.34;
	vec3 emissive = vec3(0.0);

	if (kind <= 2) {
		// Multi-scale open-graded asphalt with aggregate grain, subtle tar repairs, and worn tire paths.
		vec2 warp = mat2(vec2(0.74, 0.67), vec2(-0.67, 0.74)) * coord * 0.62;
		vec3 cracks = texture(aggregate, warp).rgb;
		float defects = 0.08 + 0.50 * smoothstep(0.56, 0.92, patch_n);
		a = mix(a * 0.88, cracks * 0.76, defects);
		a *= 0.93 + 0.13 * long_scale + 0.07 * mid_scale + 0.05 * patch_n;
		// Subtle narrow bitumen tar crack seams (reuses mid_scale for lean 4K fragment cost)
		float seam_line = abs(fract((w.x * 0.09 + w.z * 0.27) + mid_scale * 1.4) - 0.5);
		float crack_dark = (1.0 - smoothstep(0.008, 0.022, seam_line)) * smoothstep(0.56, 0.88, patch_n);
		a *= 1.0 - 0.22 * crack_dark;
		pbr.g = mix(pbr.g, 0.44, crack_dark * 0.50);

		if (kind == 0) {
			float d = abs(UV.y);
			float tracks = abs(mod(d - 1.505, 3.55) - 1.775);
			float crossing = max(max(float(w.x > 1130.0 && w.x < 1210.0), float(w.x > 1327.0 && w.x < 1373.0)), smoothstep(2160.0, 2183.0, w.x));
			float wheel = 1.0 - smoothstep(0.04, 0.44, abs(tracks - 0.74));
			float dirt = smoothstep(11.62, 12.52, d) + (1.0 - smoothstep(1.54, 2.28, d));
			// Intersection turning tire patina so wide junctions never look like flat uniform grey
			float cross_patina = crossing * (0.09 * smoothstep(0.32, 0.78, mid_scale) + 0.06 * smoothstep(0.45, 0.88, patch_n));
			a = mix(a, a * vec3(1.22, 1.15, 1.03), dirt * 0.52 * (1.0 - crossing));
			a *= 1.0 - 0.11 * wheel * (1.0 - crossing) - cross_patina;
			pbr.g -= 0.11 * wheel * (1.0 - crossing) + 0.06 * cross_patina;
			ao *= 1.0 - 0.48 * dirt * dirt * (1.0 - crossing);
			// Warm overhead luminaire reflection pools inside the railway box underpass
			float tunnel_mask = clamp((1.0 - dl) * 1.45, 0.0, 1.0);
			if (tunnel_mask > 0.02) {
				float pool = 0.5 + 0.5 * sin(w.x * 0.665 + 0.4);
				float lane_glow = smoothstep(12.2, 6.5, d) * pow(pool, 2.4);
				emissive = vec3(0.055, 0.046, 0.032) * tunnel_mask * (0.35 + 0.65 * lane_glow);
				pbr.g -= 0.08 * tunnel_mask * lane_glow;
			}
			spec = 0.42;
		} else if (kind == 2) {
			// Campus parking yard: subtle stall oil/tire wear variation
			float yard_wear = smoothstep(0.48, 0.86, patch_n) * 0.10;
			a *= (1.01 - yard_wear);
			pbr.g -= 0.04 * yard_wear;
		}
	} else if (kind == 3) {
		// Thermoplastic road markings: crisp warm white with realistic aggregate micro-wear
		float wear = smoothstep(0.045, 0.125, a.g) * (0.38 + 0.28 * patch_n);
		a = mix(vec3(0.76, 0.755, 0.725), vec3(0.32, 0.31, 0.285), wear);
		pbr.g = 0.70;
		height = 0.34;
	} else if (kind == 4 || kind == 5) {
		// Grounded northern-China summer grass & suburban fields (multi-octave natural olive/ochre variation)
		vec2 uv2 = (coord.yx * vec2(-1.0, 1.0) + vec2(0.17, 0.52)) * 0.453;
		vec2 uv3 = coord * 0.145 + vec2(0.61, 0.29);
		vec3 b = texture(base_map, uv2).rgb;
		vec3 macro = texture(base_map, uv3).rgb;
		a = mix(a, b, 0.55 * patch_n);
		a = mix(a, macro, 0.28 * mid_scale);
		float g = smoothstep(0.16, 0.88, 0.52 * long_scale + 0.30 * mid_scale + 0.18 * patch_n);
		float dry = smoothstep(0.58, 0.90, variability(w.xz * 0.0085 + vec2(11.3, 4.7)));
		// Rich natural Beijing summer olive-greens with warm dry-grass & soil patches (no cartoon lime!)
		vec3 lush = vec3(0.44, 0.64, 0.29);
		vec3 olive = vec3(0.54, 0.68, 0.33);
		vec3 dry_ochre = vec3(0.64, 0.61, 0.39);
		vec3 tint = mix(mix(lush, olive, g), dry_ochre, dry * (kind == 5 ? 0.42 : 0.22));
		a *= tint * (kind == 5 ? 1.18 : 1.32);
		float lum = dot(a, vec3(0.30, 0.55, 0.15));
		a = mix(a, vec3(lum), field_desat + (kind == 5 ? 0.16 : 0.06)) * field_gain;
		pbr.g = clamp(pbr.g + 0.14, 0.78, 0.98);
		spec = 0.16;
		height = 1.15;
	} else if (kind == 6) {
		a = mix(a, vec3(dot(a, vec3(0.30, 0.55, 0.15))), 0.62) * 1.68;
		a *= 0.95 + 0.10 * patch_n;
	} else {
		a = mix(a, vec3(dot(a, vec3(0.30, 0.55, 0.15))), 0.50);
	}

	NORMAL = relief(NORMAL, VERTEX, coord, n, height);
	ROUGHNESS = clamp(pbr.g, 0.44, 0.98);
	SPECULAR = spec;
	AO = ao * pbr.r;
	AO_LIGHT_AFFECT = 0.42;
	EMISSION = emissive;
	ALBEDO = a * COLOR.rgb * mix(0.70, 1.0, occlusion.r);
}
