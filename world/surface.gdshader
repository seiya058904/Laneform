shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float green;
varying vec3 pos;
varying vec3 tint;
varying float lateral;
varying vec3 norm;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize(mat3(MODEL_MATRIX)*NORMAL);
 lateral=VERTEX.z*length(MODEL_MATRIX[2].xyz);
 tint=COLOR.rgb;
}
void fragment(){
 vec2 p=pos.xz+pos.y*vec2(.42,1.);
 float v=texture(grain,p*.21).r-.5;
 float a=texture(grain,p*.019).r-.5;
 float b=texture(grain,p*.002).r-.5;
 float c=texture(grain,p*.67).r-.5;
 float shade=1.;
 if(green<.5 && pos.x>125. && pos.x<2250.){
  float r=abs(lateral);
  float tracks=abs(abs(mod(r-1.25,3.5)-1.75)-.79);
  shade-=.095*(1.-smoothstep(.04,.49,tracks+a*.12));
  shade-=.14*smoothstep(10.9,12.5,r);
  shade-=.10*(1.-smoothstep(1.,2.3,r));
  shade*=1.-.54*(1.-smoothstep(24.,49.,abs(pos.x-.8*(pos.z+10.)-750.)))*(1.-smoothstep(-4.,0.,pos.y));
 }
 ALBEDO=tint*shade*(1.+v*.72+c*.42+a*.32+b*.31+green*(v*.8+a*.46+b*.45+c*.52));
 ROUGHNESS=.92;
}
