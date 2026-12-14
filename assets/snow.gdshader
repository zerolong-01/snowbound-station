shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec4 snow_light : source_color = vec4(0.86, 0.92, 0.97, 1.0);
uniform vec4 snow_shadow : source_color = vec4(0.72, 0.82, 0.90, 1.0);
varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 local = fract(p);
    local = local * local * (3.0 - 2.0 * local);
    return mix(mix(hash(cell), hash(cell+vec2(1.0,0.0)), local.x),
               mix(hash(cell+vec2(0.0,1.0)), hash(cell+vec2(1.0,1.0)), local.x), local.y);
}
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    float drift = noise(world_position.xz * 0.72);
    vec2 surface = abs(world_normal.y)>.55 ? world_position.xz : (abs(world_normal.x)>abs(world_normal.z) ? world_position.zy : world_position.xy);
    float grain = noise(surface * 65.0);
    float ripples = sin(world_position.x * 2.2 + world_position.z * 5.0 + drift * 5.0);
    float tone = clamp(0.78 + drift * 0.11 + grain * 0.025 + ripples * 0.012, 0.0, 1.0);
    ALBEDO = mix(snow_shadow.rgb, snow_light.rgb, tone);
    vec2 p = world_position.xz * 18.0;
    vec2 gradient = vec2(noise(p+vec2(0.04,0.0))-noise(p-vec2(0.04,0.0)), noise(p+vec2(0.0,0.04))-noise(p-vec2(0.0,0.04)));
    NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(-gradient.x,0.0,-gradient.y) * 0.18);
    ROUGHNESS = 0.77 + grain*0.12;
    SPECULAR = 0.38;
    RIM = 0.12;
    RIM_TINT = 0.65;
}
