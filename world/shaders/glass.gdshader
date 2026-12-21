shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float strength = 1.0;
uniform vec3 tint : source_color = vec3(0.14, 0.22, 0.26);
uniform float transparency = 0.16;
uniform bool from_seat = false;
void fragment(){
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float fres = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 3.6);
	float a = from_seat && !FRONT_FACING ? 0.048 : 1.0;
	ALBEDO = tint;
	SPECULAR = 0.85 * a;
	METALLIC = 0.16 * a;
	ROUGHNESS = 0.045;
	ALPHA = clamp((transparency + fres * 0.66) * strength * a, 0.004, 0.90);
	NORMAL = n;
}
