shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
    world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    float rock=1.0-smoothstep(0.66,0.93,world_normal.y);
    float strata=sin(world_position.y*2.5+sin(world_position.x*.35)*2.0)*0.025;
    ALBEDO=mix(vec3(.72,.81,.88),vec3(.28,.37,.44)+strata,rock*.85);
    ROUGHNESS=.92;
}
