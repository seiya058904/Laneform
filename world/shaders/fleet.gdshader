shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    ALBEDO=COLOR.rgb;
    NORMAL=FRONT_FACING?NORMAL:-NORMAL;
    ROUGHNESS=UV.x;
    METALLIC=UV.y;
    CLEARCOAT=COLOR.a*.72;
    CLEARCOAT_ROUGHNESS=.19;
    AO=daylight(w);
}
