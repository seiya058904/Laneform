shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
varying vec3 centre;
void vertex(){
    centre=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec2 size=vec2(length(dFdx(UV)),length(dFdy(UV)));
    float a=smoothstep(.014,.51,max(size.x,size.y));
    vec2 field=fract(UV);
    vec2 f=abs(field-.5);
    float seed=grain_hash(floor(UV)+floor(centre.xz*.01));
    float width=.287+.043*seed;
    float opening=1.-smoothstep(.233,.265,max(f.x*.25/width,f.y));
    float center=1.-smoothstep(.017,.031,f.x);
    float base=smoothstep(.452,.492,f.y);
    vec3 glass=vec3(.026,.046,.061)*(.61+seed*1.19)+.068*step(.878,seed);
    vec3 fabric=COLOR.rgb*(.843-.187*base);
    vec3 color=mix(fabric,glass,opening*(1.-.58*center));
    ALBEDO=mix(color,mix(fabric,vec3(.066),.27),a);
    ROUGHNESS=mix(.79,.33,opening*(1.-a));
    METALLIC=opening*.163;
    SPECULAR=.38;
    AO=.829;
}
