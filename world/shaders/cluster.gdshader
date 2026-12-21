shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int speed=0;
uniform int gear=1;
uniform int selector=0;
uniform bool enabled=false;
float box(vec2 p,vec2 size){
    vec2 q=abs(p)-size;
    return 1.-smoothstep(-.012,.035,max(q.x,q.y));
}
float segment(vec2 p,int num){
    if(num<0)return 0.;
    int bits[13]=int[13](63,6,91,79,102,109,125,7,127,111,94,80,0);
    int b=bits[clamp(num,0,12)];
    float h=0.;
    if ((b&1)!=0)  h+=box(p-vec2(.5,.093),vec2(.329,.061));
    if ((b&2)!=0)  h+=box(p-vec2(.861,.294),vec2(.066,.168));
    if ((b&4)!=0)  h+=box(p-vec2(.861,.706),vec2(.066,.168));
    if ((b&8)!=0)  h+=box(p-vec2(.5,.907),vec2(.329,.061));
    if ((b&16)!=0) h+=box(p-vec2(.139,.706),vec2(.066,.168));
    if ((b&32)!=0) h+=box(p-vec2(.139,.294),vec2(.066,.168));
    if ((b&64)!=0) h+=box(p-vec2(.5,.5),vec2(.329,.056));
    return clamp(h,0.,1.);
}
void fragment(){
    vec2 p=UV;
    if(selector!=0){
        float sym=box(p-vec2(.643,.5),vec2(.29,.135))+step(abs(p.y-.5),.97*(p.x-.076))*step(p.x,.52);
        ALBEDO=mix(vec3(.009),vec3(.026,1.,.139),enabled?clamp(sym,0.,1.):0.);
    }else{
        float h=box(p-vec2(.5,.325),vec2(.431,.008))+box(p-vec2(.5,.758),vec2(.431,.008));
        h+=segment((p-vec2(.193,.08))*vec2(4.3,5.42),gear==0?11:10);
        h+=segment((p-vec2(.603,.08))*vec2(4.3,5.42),gear==0?-1:gear);
        h+=segment((p-vec2(.103,.396))*vec2(4.16,3.773),speed>=100?speed/100:-1);
        h+=segment((p-vec2(.389,.396))*vec2(4.16,3.773),speed>=10?(speed/10)%10:-1);
        h+=segment((p-vec2(.675,.396))*vec2(4.16,3.773),speed%10);
        for(int j=0;j<6;j++){
            h+=box(p-vec2(.159+.126*float(j),.856),vec2(.035,.032));
        }
        ALBEDO=mix(vec3(.026,.005,.004),vec3(.95,.068,.021),clamp(h,0.,1.));
    }
}
