shader_type spatial;
render_mode unshaded,depth_draw_never, cull_disabled;
uniform sampler2D shade:source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
    ALBEDO=vec3(.0096,.011,.012);
    ALPHA=texture(shade,UV).a*.84;
}
