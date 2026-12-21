shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/access.gdshaderinc"
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D properties : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind;
uniform float metres;
uniform float field_gain = 1.0;
uniform float field_desat = 0.0;
varying vec3 w;
void vertex(){
    w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
    vec2 coord=UV/metres;
    vec2 freq=w.xz*vec2(.085,.16);
    float patch=variability(freq);
    float long_scale=variability(w.xz*.022);
    vec3 occlusion=sky_visibility(w.xz);
    float ao=daylight(w)*occlusion.r;
    vec3 a=texture(base_map,coord).rgb;
    vec3 pbr=texture(properties,coord).rgb;
    vec2 n=texture(detail_map,coord).rg*2.-1.;
    float height=.68;
    if (kind <= 2){
        // Open graded asphalt. Subtle irregular repairs without oversized cloudy blotches.
        vec2 warp=mat2(vec2(.74,.67),vec2(-.67,.74))*coord*.62;
        float defects=(.08+.52*smoothstep(.58,.93,patch));
        vec3 cracks=texture(aggregate,warp).rgb;
        a=mix(a*.88,cracks*.76,defects);
        a*=.96+.14*long_scale+.08*patch;
        if (kind == 0){
            float d=abs(UV.y);
            float tracks=abs(mod(d-1.505,3.55)-1.775);
            float crossing=max(max(float(w.x>1130. && w.x<1210.),float(w.x>1327. && w.x<1373.)),smoothstep(2160.,2183.,w.x));
            float wheel=1.-smoothstep(.04,.42,abs(tracks-.74));
            float dirt=smoothstep(11.68,12.52,d)+1.-smoothstep(1.54,2.23,d);
            a=mix(a,a*vec3(1.26,1.18,1.05),dirt*.50*(1.-crossing));
            a*=1.-.10*wheel*(1.-crossing);
            pbr.g-=.084*wheel*(1.-crossing);
            ao*=1.-.46*dirt*dirt*(1.-crossing);
        }else if (kind == 2){
            a*=1.04;
        }
    }else if (kind == 3){
        // Abrasion of thermoplastic markings with asphalt showing through.
        float wear=smoothstep(.045,.12,a.g)*(.46+.30*patch);
        a=mix(vec3(.78,.775,.745),vec3(.33,.32,.29),wear);
        pbr.g=.74;
        height=.36;
    }else if (kind == 4 || kind == 5){
        vec2 uv2=(coord.yx*vec2(-1.,1.)+vec2(.17,.52))*.453;
        vec3 b=texture(base_map,uv2).rgb;
        a=mix(a,b,.6*patch);
        float g=smoothstep(.18,.92,.6*long_scale+.4*patch);
        a*=mix(vec3(.652,1.182,.573),vec3(.539,1.344,.511),g);
        if (kind==5) a*=vec3(1.26,1.50,1.54);
        a=mix(a,vec3(dot(a,vec3(.30,.55,.15))),field_desat)*field_gain;
        height=1.2;
    }else if (kind == 6){
        a=mix(a,vec3(dot(a,vec3(.3,.55,.15))),.65)*1.84;
    }else{
        a=mix(a,vec3(dot(a,vec3(.3,.55,.15))),.53);
    }
    NORMAL=relief(NORMAL,VERTEX,coord,n,height);
    ROUGHNESS=clamp(pbr.g,.47,.98);
    SPECULAR=.31;
    AO=ao*pbr.r;
    AO_LIGHT_AFFECT=.39;
    ALBEDO=a*COLOR.rgb*mix(.72,1.,occlusion.r);
}
