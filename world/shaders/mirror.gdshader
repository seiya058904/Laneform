shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D reflected : source_color,filter_linear,repeat_disable;
uniform float curvature=.055;
void fragment(){
    vec2 q=vec2(1.-UV.x,UV.y)*2.-1.;
    vec2 coord=.5+.5*q*(1.-curvature*dot(q,q));
    ALBEDO=texture(reflected,coord).rgb*vec3(.74,.804,.84)+vec3(.014);
}
