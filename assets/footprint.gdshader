shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
    vec2 p=(UV-.5)*2.0;
    float shape=1.0-smoothstep(.68,1.0,length(p*vec2(1.0,.90)));
    float tread=smoothstep(.25,.38,abs(sin(p.y*19.0+p.x*.8)));
    ALBEDO=vec3(.22,.37,.48);
    ALPHA=shape*(.085+.075*tread);
}
