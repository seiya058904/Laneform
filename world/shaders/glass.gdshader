shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float strength=1.0;
uniform vec3 tint:source_color=vec3(.18,.275,.31);
uniform float transparency=.17;
uniform bool from_seat=false;
void fragment(){
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    float f=pow(1.0-abs(dot(n,VIEW)),4.);
    float a=from_seat && !FRONT_FACING ? .057 : 1.;
    ALBEDO=tint;
    SPECULAR=.74*a;
    METALLIC=.118*a;
    ROUGHNESS=.081;
    ALPHA=clamp((transparency+f*.62)*strength*a,.004,.89);
    NORMAL=n;
}
