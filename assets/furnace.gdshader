shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float activity : hint_range(0.0,1.0) = 0.0;
void fragment() {
 float tongues=sin(UV.x*22.0+sin(UV.y*12.0-TIME*5.0)*2.0)*.5+.5;
 float heat=clamp((1.0-UV.y)*.65+tongues*.22,.0,1.0);
 ALBEDO=mix(vec3(.65,.20,.035),vec3(1.0,.67,.23),heat);
 EMISSION=ALBEDO*(.20+activity*(.75+heat*.55));
}
