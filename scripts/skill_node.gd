extends Button

var upgrade_id = ""
var icon_texture: Texture2D
var badge_texture: Texture2D
var accent = Color("efb547")
var owned = false
var unlocked = false
var selected = false
var rank=1
var rank_font: Font

func _ready() -> void:
	for key in ["normal","hover","pressed","focus"]:add_theme_stylebox_override(key,StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size*0.5)<=35.0

func _draw() -> void:
	var c = size*0.5
	var active = selected
	var edge = Color("edba50") if owned else (accent if unlocked else Color("b2aa95"))
	var ink = Color("6b8249") if owned else (Color("735737") if unlocked else Color("b3aa93"))
	draw_circle(c+Vector2(0,4),35,Color(.3,.2,.1,.15))
	if owned or active:draw_circle(c,37,Color(edge,0.12 if owned else 0.08))
	draw_circle(c,31,Color("e1edcb") if owned else Color("fff8df"))
	draw_arc(c,31,0,TAU,64,edge,2.5 if owned or unlocked else 1.5,true)
	draw_arc(c,26.5,0,TAU,64,Color(edge,0.16),1.0,true)
	if active:
		draw_arc(c,36,0,TAU,64,Color("c78f31"),1.8,true)
	if icon_texture:
		draw_texture_rect(icon_texture,Rect2(c-Vector2(18,18),Vector2(36,36)),false,ink)
	if badge_texture:
		var badge=c+Vector2(24,24)
		draw_circle(badge,10,Color("8eac68") if owned else Color("e0d7c0"))
		draw_arc(badge,10,0,TAU,24,Color("93bda0") if owned else Color("50616c"),1,true)
		draw_texture_rect(badge_texture,Rect2(badge-Vector2(7,7),Vector2(14,14)),false,Color("e8f0e8") if owned else Color("84919a"))

	if rank>1 and rank_font:
		draw_circle(c+Vector2(-24,-24),11,Color("f3e5c5"))
		draw_string(rank_font,c+Vector2(-29,-20),"II",HORIZONTAL_ALIGNMENT_LEFT,-1,12,edge)
