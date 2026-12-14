extends Control

var game
var pops=[]
var coins=[]
var hit_time=0.0
var hit_color=Color("c7ecf3")
var coin_pulse=0.0
var bag_pulse=0.0
const MAX_POPS=10
const MAX_COINS=18

func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 z_index=8
 for i in range(MAX_POPS):
  var label=game.ui.hud_text(self,"",Vector2.ZERO,22,Color.WHITE,390,42)
  label.visible=false
  pops.append({"label":label,"life":0.0,"duration":.8,"start":Vector2.ZERO,"velocity":Vector2.ZERO})

func pop(value: String,position: Vector2,color: Color,velocity=Vector2(0,-38),duration=.8) -> void:
 var slot=pops[0]
 for entry in pops:
  if entry.life<=0:slot=entry;break
  if entry.life<slot.life:slot=entry
 slot.label.text=value;slot.label.add_theme_color_override("font_color",color)
 slot.start=Vector2(clampf(position.x,24,maxf(24,size.x-390)),clampf(position.y,36,maxf(36,size.y-70)))
 slot.velocity=velocity;slot.life=duration;slot.duration=duration
 slot.label.visible=true;slot.label.position=slot.start;slot.label.modulate=Color.WHITE

func collect(amount: float,position: Vector2,thermal: bool) -> void:
 hit_time=.15;bag_pulse=1.0
 hit_color=Color("f3c78c") if thermal else Color("bce8f1")
 var tons=game.tons_for_mass(amount)
 var value="+%.2f t" % tons if tons<1 else ("+%.1f t" % tons if tons<100 else "+%s t" % game.ui.number(int(tons)))
 pop(value,position+Vector2(-35,-55),hit_color,Vector2(10,-64 if game.tool_level>=2 else -45),.44 if game.tool_level>=2 else .65)

func gain(amount: float,origin: Vector2) -> void:
 coin_pulse=1.0
 var value="+%.1f 코인" % amount if amount<100 else "+%s 코인" % game.ui.number(int(round(amount)))
 pop(value,Vector2(438,48),Color("f5d485"),Vector2(0,-28),.88)
 var end=game.ui.coins_label.global_position+Vector2(12,20)
 for i in range(3):
  if coins.size()>=MAX_COINS:coins.pop_front()
  coins.append({"time":-i*.06,"start":origin+Vector2(i*12,-i*7),"end":end,"bend":Vector2(180,maxf(190,origin.y*.42)),"duration":.52+i*.035})

func reset() -> void:
 coins=[];hit_time=0;coin_pulse=0;bag_pulse=0
 for entry in pops:entry.life=0;entry.label.visible=false
 queue_redraw()

func _process(dt: float) -> void:
 var show=game.started and not game.suspended and not game.cinematic
 for entry in pops:
  entry.life=maxf(0,entry.life-dt)
  entry.label.visible=entry.life>0 and show
  if entry.life<=0:continue
  var u=1-entry.life/entry.duration
  entry.label.position=entry.start+entry.velocity*u
  entry.label.modulate.a=minf(1,entry.life/.24)
  entry.label.scale=Vector2.ONE*(1+.10*exp(-u*14))
 for i in range(coins.size()-1,-1,-1):
  coins[i].time+=dt
  if coins[i].time>coins[i].duration:coins.remove_at(i)
 hit_time=maxf(0,hit_time-dt)
 coin_pulse=maxf(0,coin_pulse-dt*4)
 bag_pulse=maxf(0,bag_pulse-dt*5)
 game.ui.coins_label.scale=Vector2.ONE*(1+coin_pulse*.055)
 game.ui.bag_label.pivot_offset=Vector2(game.ui.bag_label.size.x,18)
 game.ui.bag_label.scale=Vector2.ONE*(1+bag_pulse*.035)
 visible=show
 queue_redraw()

func _draw() -> void:
 if hit_time>0:
  var u=hit_time/.15
  var center=size*.5
  for side in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
   draw_line(center+side*(8+(1-u)*5),center+side*(14+(1-u)*5),Color(.03,.09,.12,u*.75),4,true)
   draw_line(center+side*(8+(1-u)*5),center+side*(14+(1-u)*5),Color(hit_color,u),2,true)
 for coin in coins:
  if coin.time<0:continue
  var t=clampf(coin.time/coin.duration,0,1)
  var a=coin.start.lerp(coin.bend,t);var b=coin.bend.lerp(coin.end,t)
  var p=a.lerp(b,t)
  var alpha=sin(PI*t)
  draw_circle(p,6.5,Color(.12,.15,.12,alpha*.85))
  draw_circle(p,4.5,Color(1,.76,.3,alpha))
  draw_arc(p,3,0,TAU,12,Color(1,.93,.67,alpha),1,true)
