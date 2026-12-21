shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/access.gdshaderinc"
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D properties : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind;
uniform float metres;
varying vec3 w;
varying vec3 world_n;
void vertex(){
    w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 an=abs(world_n);
    vec2 planar=an.y>max(an.x,an.z)?w.xz:vec2(an.x>an.z?w.z:w.x,-w.y);
    vec2 tex=planar/metres;
    vec3 c=texture(base_map,tex).rgb;
    vec3 pbr=texture(properties,tex).rgb;
    vec2 n=texture(detail_map,tex).rg*2.-1.;
    float dirt=variability(vec2(w.x+w.z,w.y*.28)*.47);
    vec3 rays=sky_visibility(w.xz);
    float shade=daylight(w)*mix(1.,rays.g*mix(1.,rays.b,.52),.72*(1.-smoothstep(.14,4.68,w.y)));
    float intensity=.42;
    float gray=dot(c,vec3(.30,.55,.15));
    if(kind==0){
        // Precast panels
        c=mix(vec3(gray),c,.24);
        vec3 broad=texture(base_map,tex*vec2(-.433,.716)+vec2(.147,.39)).rgb;
        float stain=dot(broad,vec3(.31,.51,.18));
        float splash=1.-smoothstep(-6.9,-5.1,w.y);
        float base_damp=1.-.19*splash*step(520.,w.x)*step(w.x,1030.);
        c=mix(vec3(.80),c*1.30,.14+.19*smoothstep(.44,.82,dirt))*(.86+dirt*.085+.18*stain)*base_damp;
        intensity=.45;
    }else if (kind==1){
        float joint=min(abs(fract(planar.x*.98)-.5),.5);
        float gap=1.-smoothstep(.002,.007+fwidth(planar.x)*.4,joint);
        c=vec3(.57+gray*.61-gap*(1.-smoothstep(.0,.17,fwidth(planar.x)))*.31);
    }else if(kind==2){
        c=vec3(.845+gray*.24)*(.925+.095*dirt);
        intensity=.16;
    }else if(kind==3){
        c*=1.44;
        intensity=.94;
    }else{
        c=mix(vec3(gray),c,.14)*1.35;
    }
    NORMAL=relief(NORMAL,VERTEX,tex,n,intensity);
    ALBEDO=c*COLOR.rgb;
    AO=shade*pbr.r;
    AO_LIGHT_AFFECT=.25;
    ROUGHNESS=clamp(pbr.g,.52,.96);
    SPECULAR=.33;
}
