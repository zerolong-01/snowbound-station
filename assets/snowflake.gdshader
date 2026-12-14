shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void vertex() {
    mat4 billboard=MODEL_MATRIX;
    billboard[0]=vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.0);
    billboard[1]=vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.0);
    billboard[2]=vec4(INV_VIEW_MATRIX[2].xyz*length(MODEL_MATRIX[2].xyz),0.0);
    MODELVIEW_MATRIX=VIEW_MATRIX*billboard;
}
void fragment() {
    float shape=1.0-smoothstep(.15,.5,length(UV-.5));
    ALBEDO=vec3(.91,.96,1.0);
    ALPHA=shape*.72*smoothstep(2.5,6.0,length(VERTEX));
}
