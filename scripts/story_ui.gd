extends Control
var game
var guide: Control
var lesson_heading: Label
var lesson_title: Label
var lesson_body: Label
var lesson_status: Label
var lesson_meter
var radio_group: Control
var radio_speaker: Label
var radio_body: Label
var radio_footer: Label
var target_label: Label
var pin=Vector2.ZERO
var pin_on=false
var offscreen=false
var phase=0.0

func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=4
 var card=game.ui.hud_card(self,"FieldGuide",Rect2(28,282,560,290),Vector2.ZERO)
 guide=card.get_parent()
 lesson_heading=game.ui.text(card,"",Vector2(20,15),16,game.ui.TEAL,520,28)
 lesson_heading.add_theme_font_override("font",game.ui.font)
 lesson_title=game.ui.text(card,"",Vector2(20,51),23,game.ui.INK,520,38)
 lesson_body=game.ui.text(card,"",Vector2(20,99),19,game.ui.INK,520,83)
 lesson_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 lesson_body.add_theme_constant_override("line_spacing",5)
 lesson_status=game.ui.text(card,"",Vector2(20,188),16,game.ui.TEAL,520,30)
 lesson_meter=game.ui.widget_gauge(card,Rect2(20,225,520,14))
 var keys=game.ui.text(card,"",Vector2(20,252),16,game.ui.MUTED,520,27)
 keys.name="Keys"
 radio_group=game.ui.hud_group(self,"Radio",Rect2(28,-406,660,220),Vector2(0,1))
 var radio_card=game.ui.Widgets.Card.new();radio_card.size=Vector2(660,220);radio_group.add_child(radio_card)
 radio_speaker=game.ui.text(radio_card,"",Vector2(20,15),16,game.ui.TEAL,620,28)
 radio_speaker.add_theme_font_override("font",game.ui.font)
 radio_body=game.ui.text(radio_card,"",Vector2(20,54),20,game.ui.INK,620,120)
 radio_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 radio_body.add_theme_constant_override("line_spacing",6)
 radio_footer=game.ui.text(radio_card,"M 작업 수첩 · 무전 기록",Vector2(20,183),16,game.ui.MUTED,620,26)
 target_label=game.ui.text(self,"",Vector2.ZERO,18,game.ui.INK,280,36)
 target_label.add_theme_color_override("font_color",Color("62492f"))
 target_label.add_theme_constant_override("outline_size",0)
 target_label.add_theme_stylebox_override("normal",game.ui.style(Color("fff7df"),9,Color("c4ac83")))
 target_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _process(dt: float) -> void:
 phase+=dt
 var active=game.started and not game.suspended and not game.cinematic
 guide.visible=active and game.story.tutorial_active()
 if guide.visible:
  var lesson=game.story.lesson()
  lesson_heading.text="하늘의 현장 실습 · %d / %d" % [game.story.step+1,game.story.LESSON_COUNT]
  lesson_title.text=lesson.title;lesson_body.text=lesson.body;lesson_status.text=lesson.status
  lesson_meter.value=(game.story.step+lesson.progress)/float(game.story.LESSON_COUNT)*100
  lesson_status.get_parent().get_node("Keys").text="행동 완료 후 다음 단계 · BACK 수첩" if game.using_controller else "행동 완료 후 다음 단계 · M 작업 수첩"
 radio_group.visible=active and game.story.radio_time>0 and not game.story.radio.is_empty()
 if radio_group.visible:
  radio_speaker.text="무전 / 하늘 · "+game.story.radio.title
  radio_body.text=game.story.radio.body
  radio_group.modulate.a=minf(1,game.story.radio_time/1.2)
  radio_footer.text="BACK 작업 수첩 · 무전 기록" if game.using_controller else "M 작업 수첩 · 무전 기록"
 var target=game.story.target() if active else {}
 pin_on=not target.is_empty();target_label.visible=pin_on
 if pin_on:
  var point: Vector3=target.point
  var distance=Vector2(game.player.position.x-point.x,game.player.position.z-point.z).length()
  var screen=game.camera.unproject_position(point)
  var center=size*.5
  var behind=game.camera.is_position_behind(point)
  if behind:
   var local=game.camera.to_local(point)
   var direction=Vector2(local.x,-local.y)
   if direction.length()<.01:direction=Vector2(1,0)
   screen=center+direction.normalized()*size.x
  offscreen=behind or not Rect2(Vector2(144,170),size-Vector2(288,410)).has_point(screen)
  pin=Vector2(clampf(screen.x,154,size.x-154),clampf(screen.y,184,size.y-254))
  target_label.position=pin+Vector2(-130,18)
  target_label.text="%s · %dm" % [target.name,int(ceil(distance))]
 queue_redraw()

func _draw() -> void:
 if not pin_on:return
 var color=Color(1,.78,.38,.8+sin(phase*4)*.15)
 var points=PackedVector2Array([pin+Vector2(0,-9),pin+Vector2(8,0),pin+Vector2(0,9),pin+Vector2(-8,0),pin+Vector2(0,-9)])
 draw_polyline(points,Color(.03,.08,.1,.9),5,true)
 draw_polyline(points,color,2,true)
 if offscreen:
  var direction=(pin-size*.5).normalized()
  var side=direction.orthogonal()
  draw_polyline(PackedVector2Array([pin-direction*6+side*5,pin+direction*4,pin-direction*6-side*5]),color,2,true)
