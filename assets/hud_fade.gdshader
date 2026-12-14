shader_type canvas_item;
render_mode unshaded;
void fragment() {
    float top=1.0-smoothstep(0.0,.23,UV.y);
    float bottom=smoothstep(.78,1.0,UV.y);
    COLOR=vec4(.025,.055,.075,top*.20+bottom*.14);
}
