extends Control

# Original railway night poster, built from authored vector silhouettes.
# Layered depth and sparse typography reference adventure-game title screens.
var elapsed=0.0
var finishes={}

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func shape(points: Array,color: Color) -> void:draw_colored_polygon(PackedVector2Array(points),color)
func line(points: Array,color: Color,width: float) -> void:draw_polyline(PackedVector2Array(points),color,width,true)
func round_box(rect: Rect2,color: Color,radius: int) -> void:
 var key=str(color)+str(radius)
 if not finishes.has(key):
  var style=StyleBoxFlat.new();style.bg_color=color;style.set_corner_radius_all(radius);finishes[key]=style
 draw_style_box(finishes[key],rect)

func pine(x: float,bottom: float,height: float,color: Color,lean=0.0) -> void:
 var top=bottom-height
 line([Vector2(x,bottom),Vector2(x+lean,top)],color,4)
 for layer in range(7):
  var y=top+height*(.13+layer*.105)
  var radius=height*(.025+layer*.017)
  shape([Vector2(x+lean*(1-float(layer)/8),y-height*.09),Vector2(x-radius,y+height*.13),Vector2(x-radius*.26,y+height*.08),Vector2(x+radius*.9,y+height*.14)],color)

func _draw() -> void:
 var factor=maxf(size.x/1920.0,size.y/1080.0)
 var origin=(size-Vector2(1920,1080)*factor)*.5
 draw_set_transform(origin,0,Vector2.ONE*factor)
 draw_rect(Rect2(0,0,1920,1080),Color("102b39"))
 # Long cloud bands and distant, hand-placed ridge profiles.
 shape([Vector2(600,205),Vector2(870,174),Vector2(1200,184),Vector2(1440,160),Vector2(1820,193),Vector2(1920,226),Vector2(1380,217),Vector2(1040,228)],Color("193745"))
 shape([Vector2(850,307),Vector2(1150,280),Vector2(1510,297),Vector2(1770,264),Vector2(1920,280),Vector2(1920,320),Vector2(1350,323)],Color("1b3b48"))
 shape([Vector2(0,600),Vector2(180,491),Vector2(300,527),Vector2(486,423),Vector2(690,507),Vector2(908,393),Vector2(1060,454),Vector2(1190,418),Vector2(1430,510),Vector2(1650,390),Vector2(1790,479),Vector2(1920,435),Vector2(1920,1080),Vector2(0,1080)],Color("375462"))
 shape([Vector2(0,706),Vector2(237,622),Vector2(430,650),Vector2(620,567),Vector2(827,630),Vector2(1065,530),Vector2(1235,590),Vector2(1410,553),Vector2(1650,633),Vector2(1920,535),Vector2(1920,1080),Vector2(0,1080)],Color("294854"))
 for i in range(24):
  var x=650+i*57
  pine(x,765-sin(i*.8)*24,100+fmod(i*37,130),Color("203c48"),sin(i)*7)
 # Snow fields, a small closed station and the water-tower silhouette.
 shape([Vector2(0,901),Vector2(430,821),Vector2(720,805),Vector2(985,733),Vector2(1310,742),Vector2(1560,707),Vector2(1920,731),Vector2(1920,1080),Vector2(0,1080)],Color("79949e"))
 shape([Vector2(0,966),Vector2(480,895),Vector2(902,860),Vector2(1270,885),Vector2(1600,823),Vector2(1920,861),Vector2(1920,1080),Vector2(0,1080)],Color("abc0c7"))
 for x in [1155,1213]:line([Vector2(x,684),Vector2(x-14,787)],Color("28414a"),6)
 line([Vector2(1155,688),Vector2(1199,785),Vector2(1213,688),Vector2(1141,785)],Color("28414a"),3)
 round_box(Rect2(1144,609,81,89),Color("2c424a"),4)
 draw_line(Vector2(1145,639),Vector2(1225,639),Color("68818b"),3,true)
 draw_line(Vector2(1145,677),Vector2(1225,677),Color("68818b"),3,true)
 shape([Vector2(1134,609),Vector2(1186,584),Vector2(1236,609)],Color("a4bac3"))
 draw_rect(Rect2(1490,618,270,157),Color("253e48"))
 shape([Vector2(1467,620),Vector2(1598,554),Vector2(1792,620)],Color("142f3b"))
 line([Vector2(1465,620),Vector2(1598,554),Vector2(1794,620)],Color("afc3ca"),7)
 for x in [1527,1603,1681]:
  draw_rect(Rect2(x,662,42,59),Color("d9b98b"))
  draw_line(Vector2(x+21,663),Vector2(x+21,721),Color("46515a"),3,true)
  draw_line(Vector2(x,693),Vector2(x+42,693),Color("46515a"),3,true)
 draw_rect(Rect2(1482,768,298,10),Color("1d3640"))
 # Railway lines carry the eye toward the locomotive.
 for i in range(22):
  var x=720+i*60
  draw_line(Vector2(x,840+(x-720)*.115),Vector2(x+15,861+(x-720)*.115),Color("4c636c"),6,true)
 line([Vector2(695,837),Vector2(1920,979)],Color("2d4651"),7)
 line([Vector2(695,856),Vector2(1920,1003)],Color("36515b"),6)
 line([Vector2(695,833),Vector2(1920,975)],Color("cbd8db"),2)
 # The train is a restrained silhouette with a single warm light source.
 draw_set_transform(origin+Vector2(873,676)*factor,.045,Vector2.ONE*factor)
 round_box(Rect2(0,39,248,116),Color("8c5550"),3)
 draw_rect(Rect2(-10,29,268,15),Color("142e39"))
 draw_line(Vector2(-4,28),Vector2(251,28),Color("bdcdd0"),6,true)
 draw_rect(Rect2(0,112,248,9),Color("d0b38a"))
 for x in [23,77,131,185]:
  draw_rect(Rect2(x,54,34,43),Color("cfb68e"))
  draw_line(Vector2(x+17,54),Vector2(x+17,97),Color("4d5759"),2,true)
 round_box(Rect2(276,0,126,160),Color("a56b59"),4)
 draw_rect(Rect2(264,-12,150,18),Color("132e3b"))
 draw_line(Vector2(267,-14),Vector2(415,-14),Color("c7d3d5"),7,true)
 for x in [296,347]:draw_rect(Rect2(x,20,35,55),Color("e3c599"))
 round_box(Rect2(389,67,194,92),Color("9b6354"),42)
 for x in [437,501,558]:draw_line(Vector2(x,73),Vector2(x,151),Color("465460"),7,true)
 draw_rect(Rect2(500,8,28,68),Color("142e3a"))
 round_box(Rect2(492,2,43,17),Color("172f3b"),3)
 draw_rect(Rect2(-5,154,607,18),Color("17313d"))
 for x in [42,201,320,435,549]:
  draw_circle(Vector2(x,180),31,Color("132d39"))
  draw_arc(Vector2(x,180),23,0,TAU,32,Color("7a8e94"),3,true)
  for spoke in range(6):
   var a=spoke*TAU/6
   draw_line(Vector2(x,180),Vector2(x,180)+Vector2(cos(a),sin(a))*20,Color("637d87"),2,true)
  draw_circle(Vector2(x,180),5,Color("acb7b2"))
 line([Vector2(319,184),Vector2(550,184)],Color("c2c8bd"),5)
 draw_circle(Vector2(593,78),13,Color("e8c38c"))
 shape([Vector2(605,67),Vector2(967,27),Vector2(967,179),Vector2(605,89)],Color(.93,.79,.56,.07))
 for i in range(6):draw_circle(Vector2(593,78),15+i*8,Color(.95,.80,.57,.035*(1-float(i)/6)))
 # A thin, drifting steam plume and foreground pines frame the poster.
 draw_set_transform(origin,0,Vector2.ONE*factor)
 line([Vector2(1388,675),Vector2(1381,628),Vector2(1402,588),Vector2(1398,550),Vector2(1420,518)],Color(.68,.79,.82,.16),25)
 pine(1905,1055,550,Color("102b37"),-25)
 pine(1817,1019,350,Color("17333f"),11)
 pine(0,1080,650,Color("102a36"),-13)
 pine(526,1080,286,Color("193640"),12)
 # Menu space remains quiet; flakes drift behind the text, never over it.
 for i in range(62):
  var x=fposmod(i*193.7-elapsed*(11+i%4*3),1990)-35
  var y=fposmod(i*127.3+elapsed*(14+i%5*2),1140)-30
  draw_line(Vector2(x,y),Vector2(x-3,y+5),Color(.82,.90,.92,.13+float(i%3)*.04),1,true)

func _process(dt: float) -> void:
 if not is_visible_in_tree():return
 elapsed+=dt
 queue_redraw()
