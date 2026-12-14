shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_position;
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec2 p = world_position.xz;
    float side = abs(p.x) + sin(p.y * 0.19) * 1.2;
    float end = abs(p.y + 0.5) + sin(p.x * 0.16 + 0.7);
    float yard = (1.0 - smoothstep(40.0, 52.0, side)) * (1.0 - smoothstep(25.0, 35.0, end));
    float grain = sin(p.x * 43.7 + sin(p.y * 21.3)) * sin(p.y * 38.2 + p.x * 11.7);
    ALBEDO = mix(vec3(0.91, 0.95, 0.93), vec3(0.53, 0.64, 0.67), yard) + grain * 0.006;
    ROUGHNESS = 0.96;
    SPECULAR = 0.16;
}
