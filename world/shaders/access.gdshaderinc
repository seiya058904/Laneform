// Per-texel accessibility of horizontal receivers, low walls and high tree crowns.
// Linear three-channel atlas from spatial occluders, see creation/skylight.py.
uniform sampler2D sky_road : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sky_school : filter_linear_mipmap_anisotropic,repeat_disable;
vec3 sky_visibility(vec2 p){
    vec2 uv=(p+vec2(128.,256.))*vec2(3./8192.,3./1536.);
    vec2 st=(p+vec2(210.,8.))*vec2(8./4096.,8./3072.);
    vec2 r=min(uv,1.-uv);
    vec2 yard=min(st,1.-st);
    float d=smoothstep(.001,.017,min(r.x,r.y));
    float campus=smoothstep(.0,.032,min(yard.x,yard.y));
    vec3 wide=mix(vec3(1.),texture(sky_road,uv).rgb,d);
    return mix(wide,texture(sky_school,st).rgb,campus);
}
