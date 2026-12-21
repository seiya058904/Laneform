shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
varying vec3 w;
varying vec3 n;
void vertex(){
    w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 v=normalize(CAMERA_POSITION_WORLD-w);
    float incidence=abs(dot(v,n));
    vec3 t=cross(n,vec3(0.,1.,0.));
    vec2 inward=vec2(dot(t,v),v.y)/max(.16,incidence);
    vec2 back=UV-vec2(inward.x,-inward.y)*.493;
    float upper=smoothstep(.49,.67,back.y);
    float a=variability(w.xz*.19+vec2(.19,w.y*.43));
    float shade=.27+.37*a+.25*upper;
    float tube=smoothstep(.22,.24,back.y)*(1.-smoothstep(.24,.273,back.y))*smoothstep(.18,.27,back.x)*(1.-smoothstep(.68,.73,back.x));
    ALBEDO=COLOR.rgb*shade*1.52;
    METALLIC=.36;
    ROUGHNESS=.128+.085*a;
    CLEARCOAT=.87;
    CLEARCOAT_ROUGHNESS=.077;
    SPECULAR=.76;
    EMISSION=vec3(.128,.116,.093)*tube*(1.-smoothstep(.45,.81,a));
    AO=.831;
}
