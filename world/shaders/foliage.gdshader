shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D atlas:source_color,filter_linear_mipmap,repeat_disable;
uniform float scale_wind=.026;
uniform bool is_tuft=false;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float phase=dot(p.xz,vec2(.271,.216))+TIME*1.74;
    float gust=sin(phase)+.38*sin(2.1*phase+.641*p.y);
    float waviness=gust+.153*sin(4.8*TIME+p.z*5.9+p.y*8.2+p.x*5.9);
    float spring=1.-fract(UV.y*1.998+.001);
    vec3 sway=(VIEW_MATRIX*vec4(vec3(.89,.08,.44)*waviness*scale_wind*(.53+.44*spring),0.)).xyz;
    // Apply in world metres. A small rigid offset and a flexible tip keep forks attached.
    VERTEX+=transpose(mat3(MODELVIEW_MATRIX))*sway/max(vec3(.003),vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),
        dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz)));
}
void fragment(){
    vec4 leaf=texture(atlas,UV,-.255);
    float level=log2(max(1.,max(length(dFdx(UV)*vec2(3072.,2048.)),length(dFdy(UV)*vec2(3072.,2048.)))));
    float coverage=mix(.512,.334,smoothstep(2.,6.5,level));
    ALPHA=leaf.a;
    ALPHA_SCISSOR_THRESHOLD=is_tuft ? mix(.62,.42,smoothstep(1.5,5.5,level)) : coverage;
    // Canopy normals are authored as a continuous volume, not flipped with the cards.
    vec3 n=normalize(NORMAL);
    NORMAL=is_tuft ? normalize(mix(n, vec3(0.,1.,0.), 0.72)) : normalize(n+vec3(0.,0.,.095));
    vec3 c=leaf.rgb*COLOR.rgb;
    if (is_tuft) {
        c = mix(c, vec3(0.18, 0.27, 0.12), 0.34);
    }
    ALBEDO=c;
    BACKLIGHT=c*(is_tuft ? vec3(.12,.16,.08) : vec3(.23,.28,.13));
    ROUGHNESS=is_tuft ? .90 : .754;
    SPECULAR=is_tuft ? .08 : .18;
}
