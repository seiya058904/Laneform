// Bridge daylight factor. x-.83*z follows the railway skew, not distance to camera.
float daylight(vec3 p) {
    float k = p.x - .89*p.z;
    float ceiling = min(k-745.75, 784.9-k);
    float influence = smoothstep(-3.4, 9.5, ceiling);
    influence=max(influence,.69*(1.-smoothstep(1.5,9.4,abs(p.x-.809*p.z-804.))));
    float low = 1.0 - smoothstep(-0.85, .25, p.y);
    return 1.0 - .86*influence*low;
}
float grain_hash(vec2 p) {
    vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    p3 += dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float variability(vec2 p){
    vec2 a=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(grain_hash(a),grain_hash(a+vec2(1.,0.)),u.x),
               mix(grain_hash(a+vec2(0.,1.)),grain_hash(a+vec2(1.,1.)),u.x),u.y);
}
vec3 relief(vec3 normal, vec3 view_pos,vec2 uv,vec2 n,float amount){
    vec3 dp1=dFdx(view_pos), dp2=dFdy(view_pos);
    vec2 dt1=dFdx(uv), dt2=dFdy(uv);
    vec3 u=cross(dp2,normal),v=cross(normal,dp1);
    vec3 t=u*dt1.x+v*dt2.x, b=u*dt1.y+v*dt2.y;
    float e=inversesqrt(max(1e-12,max(dot(t,t),dot(b,b))));
    return normalize(normal + amount*e*(t*n.r - b*n.g));
}
