shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform sampler2D pattern : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float amount=.2;
uniform float size=.14;
uniform float sheen=.2;
uniform float rough=.78;
varying vec3 object_p;
varying vec3 object_n;
varying vec3 w;
void vertex(){
    object_p=VERTEX;
    object_n=NORMAL;
    w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 a=abs(object_n);
    vec2 uv=(a.x>max(a.y,a.z)?object_p.zy:a.y>a.z?object_p.xz:object_p.xy)/size;
    vec3 m=texture(pattern,uv).rgb;
    ALBEDO=COLOR.rgb*(.84+.264*m.b);
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    NORMAL=relief(n,VERTEX,uv,2.*m.rg-1.,amount);
    SPECULAR=sheen;
    ROUGHNESS=clamp(rough+.13*(.5-m.b),.4,.99);
    AO=daylight(w)*.72;
}
