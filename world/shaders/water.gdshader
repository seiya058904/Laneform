shader_type spatial;
render_mode cull_disabled;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 x=w.xz;
    vec2 ripple=vec2(sin(dot(x,vec2(3.08,11.2))+TIME*1.43),cos(dot(x,vec2(6.81,-3.49))-TIME*1.77));
    ripple+=.51*vec2(cos(dot(x,vec2(9.06,17.73))+TIME*1.93),sin(dot(x,vec2(14.35,-12.1))+TIME*.92));
    NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.023*ripple.x,1.,.046*ripple.y));
    ALBEDO=COLOR.rgb;
    SPECULAR=.34;
    METALLIC=.251;
    ROUGHNESS=.163;
    CLEARCOAT=.788;
    CLEARCOAT_ROUGHNESS=.131;
}
