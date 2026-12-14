extends RefCounted

# Code-drawn paper cards and original icons, shared by the resource HUD.
class Card extends Control:
 var paper=StyleBoxFlat.new()
 func _init() -> void:
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  set_meta("paper_ui",true)
  paper.bg_color=Color("fff7df");paper.border_color=Color("ad8855")
  paper.set_border_width_all(3);paper.set_corner_radius_all(19)
  paper.shadow_color=Color(.30,.22,.10,.20);paper.shadow_size=5;paper.shadow_offset=Vector2(0,4)
 func _draw() -> void:draw_style_box(paper,Rect2(Vector2.ZERO,size))

class Gauge extends Control:
 var value=0.0:
  set(next):value=clampf(next,0,100);queue_redraw()
 var shown=0.0
 var fill_color=Color("83bfcb")
 var full_color=Color("efbc51")
 var track=StyleBoxFlat.new()
 var fill=StyleBoxFlat.new()
 func _init() -> void:
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  track.bg_color=Color("e8d9b8");track.border_color=Color("cbb58d");track.set_border_width_all(1)
 func _process(dt: float) -> void:
  if absf(shown-value)<.02:shown=value;return
  shown=lerpf(shown,value,minf(1,dt*18));queue_redraw()
 func _draw() -> void:
  var radius=int(size.y*.5)
  track.set_corner_radius_all(radius);fill.set_corner_radius_all(radius)
  draw_style_box(track,Rect2(Vector2.ZERO,size))
  fill.bg_color=full_color if value>=99.95 else fill_color
  if shown>0:draw_style_box(fill,Rect2(1,1,maxf(0,(size.x-2)*shown/100),size.y-2))

class Icon extends Control:
 var kind="coin"
 const EDGE=Color("795434")
 func _init() -> void:mouse_filter=Control.MOUSE_FILTER_IGNORE
 func rounded(rect: Rect2,color: Color,radius=7) -> void:
  var box=StyleBoxFlat.new();box.bg_color=color;box.border_color=EDGE;box.set_border_width_all(3);box.set_corner_radius_all(radius)
  draw_style_box(box,rect)
 func _draw() -> void:
  draw_set_transform(Vector2.ZERO,0,size/Vector2(64,64))
  if kind=="coin":
   draw_circle(Vector2(32,33),26,Color("dcb155"))
   draw_circle(Vector2(32,31),24,EDGE);draw_circle(Vector2(32,31),21,Color("f4cd55"))
   draw_arc(Vector2(32,31),16,-PI*.8,-PI*.12,24,Color("fff0a3"),3,true)
   var points=PackedVector2Array()
   for i in range(10):
    var angle=-PI*.5+i*PI/5
    points.append(Vector2(32,31)+Vector2(cos(angle),sin(angle))*(11 if i%2==0 else 5))
   draw_colored_polygon(points,Color("bb861e"))
  elif kind=="bag":
   draw_arc(Vector2(32,17),13,PI,TAU,24,EDGE,5,true)
   rounded(Rect2(12,16,40,41),Color("bf8b59"),10)
   rounded(Rect2(12,14,40,22),Color("daaa74"),10)
   rounded(Rect2(20,38,24,15),Color("eed2a0"),4)
   rounded(Rect2(28,28,8,12),Color("f6d264"),2)
  elif kind=="snow":
   draw_circle(Vector2(32,32),25,EDGE);draw_circle(Vector2(32,32),22,Color("d4eae1"))
   for i in range(6):
    var direction=Vector2(cos(i*TAU/6),sin(i*TAU/6));var side=direction.orthogonal()
    draw_line(Vector2(32,32),Vector2(32,32)+direction*16,Color("5798a0"),3,true)
    for sign in [-1,1]:draw_line(Vector2(32,32)+direction*10,Vector2(32,32)+direction*6+side*sign*5,Color("5798a0"),2,true)
  elif kind=="blower":
   rounded(Rect2(8,25,47,29),Color("82b9ba"),8)
   draw_circle(Vector2(27,39),15,EDGE);draw_circle(Vector2(27,39),11,Color("d4e7d8"))
   for i in range(4):
    var direction=Vector2(cos(i*TAU/4+.5),sin(i*TAU/4+.5))
    draw_line(Vector2(27,39),Vector2(27,39)+direction*8,EDGE,3,true)
   draw_polyline(PackedVector2Array([Vector2(44,28),Vector2(43,12),Vector2(26,12)]),EDGE,5,true)
  elif kind=="thermal":
   rounded(Rect2(8,22,33,23),Color("e5ae61"),7)
   rounded(Rect2(38,26,17,15),Color("9ebcba"),3)
   rounded(Rect2(15,42,13,16),Color("b38b66"),3)
   for i in range(3):draw_polyline(PackedVector2Array([Vector2(52,8+i*7),Vector2(57,5+i*7),Vector2(61,8+i*7)]),Color("d58a3d"),2,true)
  else:
   draw_line(Vector2(26,38),Vector2(46,14),EDGE,7,true)
   draw_line(Vector2(26,38),Vector2(46,14),Color("d6b377"),3,true)
   draw_arc(Vector2(47,12),9,PI*.9,TAU*1.48,24,EDGE,4,true)
   var points=PackedVector2Array([Vector2(9,30),Vector2(31,41),Vector2(24,56),Vector2(8,49),Vector2(9,30)])
   draw_colored_polygon(points,Color("b4d3cb"));draw_polyline(points,EDGE,3,true)
