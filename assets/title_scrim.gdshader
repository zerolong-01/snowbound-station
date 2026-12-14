shader_type canvas_item;
render_mode unshaded;
void fragment() {
 float left=(1.0-smoothstep(0.0,.57,UV.x))*.52;
 float edge=(1.0-smoothstep(0.0,.22,UV.y))*.06+smoothstep(.8,1.0,UV.y)*.10;
 COLOR=vec4(.014,.035,.052,clamp(left+edge,0.0,.65));
}
