extends CanvasLayer

var font = preload("res://assets/Pretendard-SemiBold.otf")
var body_font=preload("res://assets/Pretendard-Regular.otf")
var notice_group: Control
const INK = Color("f0f0e7")
const MUTED = Color("a5b1b5")
const TEAL = Color("9ac7d9")
const ORANGE = Color("efb547")
var game
var shown_coins=0.0
var menu_buttons=[]
var menu_cursor: Label
var modal_shade: ColorRect
const MODAL_CANVAS=Vector2(1440,900)
var root: Control
var intro: Control
var title_scene
var story_overlay
var mission_group: Control
var modal_context=""
var mission_heading: Label
var mission_title: Label
var mission_desc: Label
var mission_status: Label
var mission_bar
var hud: Control
var modal: Control
var coins_label: Label
var bag_label: Label
var bag_bar
var bag_status: Label
var tool_icon
var prompt: Label
var tool_label: Label
var hint: Label
var toast_label: Label
var guide: Label
var departure_button: Button
var toast_time = 0.0
var reset_armed = false
var crosshair: Label
var goal_amount: Label
var goal_percent: Label
var goal_bar
var selected_upgrade = "tool_1"
var tutorial_shop_label: Label
var tree_title: Label
var tree_description: Label
var tree_requirements: Label
var tree_buy: Button
var tree_buttons = []
var tree_graph
var tree_scroll: ScrollContainer
var tree_scroll_saved=0
var skill_icons = preload("res://scripts/skill_icons.gd").new()
const Widgets=preload("res://scripts/hud_widgets.gd")
const SkillNode = preload("res://scripts/skill_node.gd")
const SkillGraph = preload("res://scripts/skill_graph.gd")

class Meter extends Control:
	var value = 0.0:
		set(next):
			value = clampf(next,0,100)
			queue_redraw()
	func _draw() -> void:
		draw_line(Vector2(2,3),Vector2(size.x-2,3),Color(.025,.055,.075,.70),7,true)
		draw_line(Vector2(2,3),Vector2(size.x-2,3),Color(.78,.87,.91,.38),3,true)
		if value>0:
			draw_line(Vector2(2,3),Vector2(maxf(2,(size.x-2)*value/100),3),Color("efb547"),4,true)

func style(color: Color, radius = 3, border = Color("546065")) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(1)
	return s

func paper_context(parent: Node) -> bool:
	var node=parent
	while node!=null:
		if node.get_meta("paper_ui",false):return true
		node=node.get_parent()
	return false

func paper_color(color: Color) -> Color:
	if color==INK:return Color("62492f")
	if color==MUTED:return Color("90785b")
	if color==TEAL:return Color("477f79")
	if color==ORANGE:return Color("a16c21")
	return color.darkened(.32) if color.get_luminance()>.56 else color

func hud_card(parent: Control,group_name: String,rect: Rect2,anchor=Vector2.ZERO) -> Control:
	var group=hud_group(parent,group_name,rect,anchor)
	var card=Widgets.Card.new();card.size=rect.size;group.add_child(card)
	return card

func widget_icon(parent: Control,kind: String,rect: Rect2):
	var icon=Widgets.Icon.new();icon.kind=kind;icon.position=rect.position;icon.size=rect.size;parent.add_child(icon)
	return icon

func widget_gauge(parent: Control,rect: Rect2):
	var gauge=Widgets.Gauge.new();gauge.position=rect.position;gauge.size=rect.size;parent.add_child(gauge)
	return gauge

func quantity(value: float) -> String:
	return "%.1f" % value if value<1000 else number(int(round(value)))

func money(value: float) -> String:
	return "%.1f" % (floorf(maxf(0,value)*10)/10) if value<100 else number(int(maxf(0,value)))

func panel(parent: Node, rect: Rect2, color = Color(0.055,0.07,0.085,0.93), radius = 3) -> Panel:
	var p = Panel.new()
	p.position = rect.position
	p.size = rect.size
	if paper_context(parent):
		var paper_style=style(Color("fff8e5") if color.get_luminance()<.3 else color,maxi(12,radius),Color("b39362"))
		paper_style.set_border_width_all(2)
		paper_style.shadow_color=Color(.32,.24,.13,.17);paper_style.shadow_size=5;paper_style.shadow_offset=Vector2(0,4)
		p.add_theme_stylebox_override("panel",paper_style)
	else:p.add_theme_stylebox_override("panel",style(color,radius))
	parent.add_child(p)
	return p

func text(parent: Node, value: String, pos: Vector2, font_size = 16, color = INK, width = 450, height = 40) -> Label:
	var l = Label.new()
	l.position = pos
	l.size = Vector2(width,height)
	l.text = value
	l.add_theme_font_override("font",body_font if font_size<22 else font)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",paper_color(color) if paper_context(parent) else color)
	l.add_theme_color_override("font_outline_color",Color(0,0,0,0.7))
	l.add_theme_constant_override("outline_size",0 if paper_context(parent) else 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Node, value: String, rect: Rect2, callback: Callable, primary = false) -> Button:
	var b = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = value
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",Color("172027") if primary else INK)
	b.add_theme_color_override("font_hover_color",Color("172027") if primary else ORANGE)
	b.add_theme_color_override("font_focus_color",Color("172027") if primary else INK)
	b.add_theme_stylebox_override("normal",style(ORANGE if primary else Color("273237"),3))
	b.add_theme_stylebox_override("hover",style(Color("ffd174") if primary else Color("35454c"),3))
	b.add_theme_stylebox_override("pressed",style(Color("bc8c31") if primary else Color("1e292f"),3))
	b.add_theme_stylebox_override("focus",style(Color(0,0,0,0),3,ORANGE))
	b.add_theme_stylebox_override("disabled",style(Color("273237"),3))
	b.add_theme_color_override("font_disabled_color",Color("6e7e85"))
	if paper_context(parent):
		for state in ["normal","hover","pressed","focus"]:
			var background=Color("f3c65c") if primary else Color("f1e5c9")
			if state=="hover":background=Color("ffe7a4")
			if state=="pressed":background=Color("e7c37b")
			b.add_theme_stylebox_override(state,style(background,9,Color("b08b54")))
		for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:b.add_theme_color_override(state,Color("65472c"))
		b.add_theme_stylebox_override("disabled",style(Color("ebe2cd"),9,Color("cdbb98")))
		b.add_theme_color_override("font_disabled_color",Color("aa987e"))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func bar(parent: Node, pos: Vector2, width: float) -> Meter:
	var p = Meter.new()
	p.position = pos
	p.size = Vector2(width,7)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func build(owner_game) -> void:
	game = owner_game
	shown_coins=game.coins
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# HUD leaves the center of the screen clear, as in the reference incremental games.
	_build_intro()
	_build_hud()
	story_overlay=preload("res://scripts/story_ui.gd").new()
	story_overlay.game=game
	hud.add_child(story_overlay)
	var notice=hud_card(root,"Notice",Rect2(-480,140,960,76),Vector2(.5,0))
	notice_group=notice.get_parent();notice_group.visible=false
	toast_label=text(notice,"",Vector2(18,10),20,INK,924,56)
	toast_label.add_theme_constant_override("line_spacing",3)
	toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_label.visible=false
	modal=Control.new()
	modal.set_meta("paper_ui",true)
	modal.size=MODAL_CANVAS
	modal.visible=false
	root.add_child(modal)
	root.resized.connect(layout_modal)
	layout_modal.call_deferred()

func layout_modal() -> void:
	if not is_instance_valid(modal):return
	var canvas=root.size if root.size.x>0 else Vector2(1920,1080)
	var factor=minf(canvas.x/MODAL_CANVAS.x,canvas.y/MODAL_CANVAS.y)*.96
	modal.scale=Vector2.ONE*factor
	modal.position=(canvas-MODAL_CANVAS*factor)*.5
	if is_instance_valid(modal_shade):
		modal_shade.position=-modal.position/factor
		modal_shade.size=canvas/factor

func hud_group(parent: Control,group_name: String,rect: Rect2,anchor: Vector2) -> Control:
	var group=Control.new()
	group.name=group_name
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	group.anchor_left=anchor.x;group.anchor_right=anchor.x
	group.anchor_top=anchor.y;group.anchor_bottom=anchor.y
	group.offset_left=rect.position.x;group.offset_top=rect.position.y
	group.offset_right=rect.end.x;group.offset_bottom=rect.end.y
	parent.add_child(group)
	return group

func hud_text(parent: Node,value: String,pos: Vector2,font_size=18,color=INK,width=450,height=40) -> Label:
	var label=text(parent,value,pos,font_size,color,width,height)
	if paper_context(parent):return label
	label.add_theme_color_override("font_outline_color",Color(.025,.055,.075,.4))
	label.add_theme_constant_override("outline_size",1)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,.16))
	label.add_theme_constant_override("shadow_offset_y",1)
	label.add_theme_constant_override("shadow_outline_size",0)
	return label

func menu_button(value: String,y: float,callback: Callable,primary=false) -> Button:
	var b=button(intro,value,Rect2(136,y,370,56),callback,primary)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",ORANGE)
	b.add_theme_color_override("font_focus_color",ORANGE)
	var select=func():
		menu_cursor.position.y=y+2
		game.audio.play("ui",-22)
	b.mouse_entered.connect(select)
	b.focus_entered.connect(select)
	menu_buttons.append(b)
	return b

func _build_intro() -> void:
	intro=Control.new()
	intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(intro)
	title_scene=preload("res://scripts/title_scene.gd").new()
	title_scene.name="Station3D"
	intro.add_child(title_scene)
	title_scene.build(game)
	var shade=ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shade_material=ShaderMaterial.new()
	shade_material.shader=preload("res://assets/title_scrim.gdshader")
	shade.material=shade_material
	intro.add_child(shade)
	text(intro,"설원역",Vector2(122,228),86,Color("e8e5da"),470,136)
	text(intro,"SNOWBOUND STATION",Vector2(132,375),18,Color("a9c2cb"),500)
	var rule=ColorRect.new();rule.position=Vector2(132,435);rule.size=Vector2(338,1);rule.color=Color(.72,.81,.84,.38);intro.add_child(rule)
	menu_cursor=text(intro,"›",Vector2(98,510),34,ORANGE,34,55)
	menu_button("계속하기" if game.has_save else "시작하기",514,game.start_game,true).grab_focus()
	var next=580
	if game.has_save:menu_button("새 게임",next,confirm_new_game);next+=66
	menu_button("설정",next,show_settings);next+=66
	menu_button("종료",next,game.quit_game)
	var footer=hud_group(intro,"TitleFooter",Rect2(132,-85,700,52),Vector2(0,1))
	text(footer,"ENTER 선택   ·   방향키 이동",Vector2.ZERO,14,Color("afc5cd"),700,25)
	text(footer,"v0.14  /  싱글 플레이",Vector2(0,30),12,Color("7899a7"),700,25)

func _build_hud() -> void:
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	hud.visible=false
	var resource=hud_card(hud,"Coins",Rect2(28,24,390,86))
	widget_icon(resource,"coin",Rect2(15,12,60,60))
	text(resource,"코인",Vector2(86,8),14,MUTED,275,25)
	coins_label=text(resource,"0.0",Vector2(84,29),34,ORANGE,280,49)
	var bag_panel=hud_card(hud,"Bag",Rect2(28,124,390,126))
	widget_icon(bag_panel,"bag",Rect2(16,28,58,58))
	text(bag_panel,"배낭",Vector2(87,12),18,INK,125,30)
	bag_status=text(bag_panel,"수거 중",Vector2(218,13),13,MUTED,145,26)
	bag_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	bag_label=text(bag_panel,"",Vector2(85,43),24,INK,280,34)
	bag_bar=widget_gauge(bag_panel,Rect2(85,88,278,20))
	var goal=hud_card(hud,"Goal",Rect2(-450,24,422,112),Vector2(1,0))
	widget_icon(goal,"snow",Rect2(15,23,55,55))
	text(goal,"제설 목표 · 눈 100만 톤",Vector2(78,12),15,INK,230,28)
	goal_percent=text(goal,"0.0%",Vector2(281,9),25,TEAL,119,35)
	goal_percent.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	goal_amount=text(goal,"0 / 1,000,000 t",Vector2(78,45),20,INK,323,29)
	goal_bar=widget_gauge(goal,Rect2(78,82,323,14))
	goal_bar.fill_color=Color("a6c97c");goal_bar.full_color=Color("a6c97c")
	mission_group=hud_group(hud,"Mission",Rect2(-450,152,422,222),Vector2(1,0))
	var mission=Widgets.Card.new();mission.size=Vector2(422,222);mission_group.add_child(mission)
	mission_heading=text(mission,"운행 준비 · 1 / 3",Vector2(21,13),16,TEAL,380,30)
	mission_title=text(mission,"",Vector2(20,49),23,INK,380,37)
	mission_desc=text(mission,"",Vector2(21,94),15,MUTED,380,52)
	mission_status=text(mission,"",Vector2(21,156),15,ORANGE,380,28)
	mission_bar=widget_gauge(mission,Rect2(21,196,380,12))
	var departure=hud_group(hud,"Departure",Rect2(-450,392,422,48),Vector2(1,0))
	departure.set_meta("paper_ui",true)
	departure_button=button(departure,"R  마지막 열차 출발",Rect2(0,0,422,48),game.depart,true)
	departure_button.visible=false
	var tool_panel=hud_card(hud,"Tool",Rect2(28,-132,342,91),Vector2(0,1))
	tool_icon=widget_icon(tool_panel,"tool",Rect2(15,16,59,59))
	text(tool_panel,"장비",Vector2(88,11),14,MUTED,230,25)
	tool_label=text(tool_panel,"튼튼한 눈삽",Vector2(85,39),21,INK,240,36)
	var hint_group=hud_card(hud,"Hint",Rect2(-420,-172,840,48),Vector2(.5,1))
	hint=text(hint_group,"",Vector2(14,10),18,INK,812,30)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var prompt_group=hud_group(hud,"Prompt",Rect2(-260,-254,520,72),Vector2(.5,1))
	prompt=hud_text(prompt_group,"",Vector2.ZERO,20,INK,520,72)
	prompt.add_theme_stylebox_override("normal",style(Color("fff7df"),10,Color("c4ac83")))
	prompt.add_theme_color_override("font_color",Color("62492f"))
	prompt.add_theme_constant_override("outline_size",0)
	prompt.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	prompt.visible=false
	var controls=hud_card(hud,"Controls",Rect2(0,-34,1920,34),Vector2(0,1))
	guide=text(controls,"",Vector2(28,7),15,MUTED,1864,26)
	var aim=hud_group(hud,"Aim",Rect2(-15,-22,30,44),Vector2(.5,.5))
	crosshair=hud_text(aim,"·",Vector2.ZERO,27,INK,30,44)
	crosshair.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func update_hud() -> void:
	if game.coins<shown_coins:shown_coins=game.coins
	coins_label.text = money(shown_coins)
	bag_label.text = "%s / %s t" % [quantity(game.tons_for_mass(game.bag)),quantity(game.tons_for_mass(game.capacity()))]
	bag_label.add_theme_font_size_override("font_size",24 if bag_label.text.length()<20 else 19)
	bag_status.text="가득 찼어요!" if game.bag>=game.capacity()-.1 else ("즉시 환전" if game.stats.remote_full>0 else "수거 중")
	bag_status.add_theme_color_override("font_color",Color("b97535") if game.bag>=game.capacity()-.1 else Color("90785b"))
	bag_bar.value = game.bag/game.capacity()*100
	goal_amount.text = "%s / 1,000,000 t" % number(game.cleared_tons())
	goal_percent.text = "%.1f%%" % (game.goal_progress()*100)
	goal_bar.value = game.goal_progress()*100
	game.world.markers[5].text="마지막 열차 · 선로 정비 중" if game.zone_progress(1)>0.6 else "눈 속에 묻힌 마지막 열차"
	tool_label.text = game.TOOL_NAMES[game.tool_level]
	tool_icon.kind=["tool","tool","blower","thermal"][game.tool_level];tool_icon.queue_redraw()
	mission_group.visible=not game.story.tutorial_active()
	var stage=game.current_repair_index()
	game.sync_objective_markers()
	if stage<3:
		var ratio=game.zone_progress(stage)
		mission_heading.text="운행 준비 · %d / 3" % (stage+1)
		mission_title.text=game.REPAIR_TITLES[stage]
		mission_desc.text=game.REPAIR_DIRECTIONS[stage]+"\n95% 정리 후 E로 복구하세요."
		mission_bar.value=minf(100,ratio/game.REQUIRED_CLEAR*100)
		if ratio>=game.REQUIRED_CLEAR:
			mission_status.text="E 복구 · %s 코인" % number(game.repair_cost(stage)) if game.coins>=game.repair_cost(stage) else "수리비 필요 · %s 코인" % number(game.repair_cost(stage))
			mission_status.add_theme_color_override("font_color",paper_color(ORANGE))
		else:
			mission_status.text="제설 %d%% / 95%% · %s 코인" % [int(ratio*100),number(game.repair_cost(stage))]
			mission_status.add_theme_color_override("font_color",Color("8b755a"))
	else:
		mission_heading.text="운행 준비 · 3 / 3 완료"
		mission_title.text="마지막 열차 출발"
		mission_desc.text="시설 복구를 모두 마쳤습니다.\n100만 톤 제설 후 R로 출발하세요." if not game.departed else "설원역의 마지막 열차가\n다시 달리기 시작했습니다."
		mission_status.text="출발 준비 완료" if game.goal_progress()>=.99999 else "마지막 제설 · %.1f%%" % (game.goal_progress()*100)
		mission_status.add_theme_color_override("font_color",paper_color(TEAL))
		mission_bar.value=game.goal_progress()*100
	departure_button.visible = game.repaired.count(true) == 3 and not game.departed and not game.story.tutorial_active()
	departure_button.disabled = game.goal_progress()<0.99999
	departure_button.text = "R  마지막 열차 출발" if game.goal_progress()>=0.99999 else "출발까지 %s톤 남음" % number(game.GOAL_TONS-game.cleared_tons())
	var dist = Vector2(game.player.position.x-9,game.player.position.z+3).length()
	if game.bag >= game.capacity()-0.1:
		hint.text = "가방이 가득 찼어요!  융설기까지 %dm" % int(dist)
	elif game.stats.remote_full>0:
		hint.text = "중앙 자동 융설 가동 · 수거한 눈을 즉시 환전합니다"
	elif game.stats.remote_rate>0:
		hint.text = "원격 융설관 가동 · 작업 중에도 수거함을 자동으로 비웁니다"
	elif game.bag > 0.5:
		hint.text = "주황색 융설기에 가까이 가면 눈이 코인이 됩니다 · %dm" % int(dist)
	else:
		hint.text = "눈을 치우면 그 아래 묻힌 승강장과 선로가 드러납니다."
	if game.story.tutorial_active() and game.story.step<=3:
		hint.text="실습 중에는 융설기에서 A로 눈을 넣으세요 · %dm" % int(dist) if game.using_controller else "실습 중에는 융설기에서 E로 눈을 넣으세요 · %dm" % int(dist)
	if game.elapsed < 25 and not game.story.tutorial_active():
		hint.text = "먼저 아래를 바라보고, 좌클릭이나 SPACE를 꾹 눌러보세요."
	guide.text = "L 스틱 이동 · R 스틱 시점 · RT 제설 · A 대화/사용 · X NPC 상점 · Y 출발 · START 메뉴" if game.using_controller else "WASD 이동   ·   마우스 시점   ·   좌클릭 / SPACE 꾹 제설   ·   E 대화/사용   ·   B NPC 상점   ·   R 출발   ·   M 작업 수첩   ·   ESC 메뉴"

func number(value: int) -> String:
	var digits = str(value)
	var result = ""
	while digits.length()>3:
		result = ","+digits.right(3)+result
		digits = digits.left(digits.length()-3)
	return digits+result

func toast(value: String) -> void:
	toast_label.text = value
	toast_time = 3.5
	toast_label.visible = true
	notice_group.visible=true

func sync_currency() -> void:
	shown_coins=game.coins
	coins_label.text=money(shown_coins)

func _process(dt: float) -> void:
	if is_instance_valid(game) and is_instance_valid(coins_label):
		shown_coins=lerpf(shown_coins,game.coins,minf(1,dt*18)) if game.coins>=shown_coins else game.coins
		if absf(shown_coins-game.coins)<.02:shown_coins=game.coins
		coins_label.text=money(shown_coins)
	if toast_time > 0:
		toast_time -= dt
		toast_label.visible = toast_time > 0
	if is_instance_valid(notice_group):notice_group.visible=toast_time>0

func open_modal(rect = Rect2(425,110,590,680)) -> Panel:
	game.suspend()
	modal_context=""
	for c in modal.get_children(): c.queue_free()
	modal.visible = true
	modal_shade=ColorRect.new()
	modal_shade.color=Color(.30,.34,.29,.29)
	modal.add_child(modal_shade)
	layout_modal()
	return panel(modal,rect,Color("141d23"),4)

func close_modal() -> void:
	var context=modal_context
	modal_context=""
	modal.visible = false
	if context=="prologue":game.story.accept_intro(false)
	game.unsuspend()

func show_shop() -> void:
	if not game.can_use_shop():
		toast("융설기 옆 정비사 하늘에게 가까이 가서 E로 대화해주세요.")
		return
	game.story.on_shop()
	var p=open_modal(Rect2(50,28,1340,844))
	modal_context="shop"
	text(p,"정비사 하늘 / 장비 연구",Vector2(26,12),14,ORANGE,700)
	text(p,"제설 작업 스킬트리",Vector2(24,46),30,INK,650)
	text(p,"%d / %d 강화 완료" % [game.purchased.size(),game.Upgrades.NODES.size()],Vector2(690,52),16,MUTED,300)
	text(p,"COINS  %s" % money(game.coins),Vector2(1050,47),25,ORANGE,270)
	tutorial_shop_label=text(p,game.story.shop_instruction(),Vector2(27,83),16,TEAL,1280,29)
	if is_instance_valid(tree_scroll):tree_scroll_saved=tree_scroll.scroll_vertical
	tree_scroll=ScrollContainer.new()
	tree_scroll.position=Vector2(24,113)
	tree_scroll.size=Vector2(1292,528)
	tree_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tree_scroll.follow_focus=true
	p.add_child(tree_scroll)
	tree_graph=SkillGraph.new()
	tree_graph.custom_minimum_size=Vector2(1272,1045)
	tree_graph.configure(game,game.Upgrades.GRAPH_POSITIONS)
	tree_scroll.add_child(tree_graph)
	for branch in range(6):
		var data=game.Upgrades.BRANCHES[branch]
		var category=text(tree_graph,data.name,Vector2(96+branch*216-84,0),16,Color(data.color),168,25)
		category.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var advanced_category=text(tree_graph,data.name+" II",Vector2(96+branch*216-84,535),14,Color(data.color),168,25)
		advanced_category.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tree_buttons=[]
	for node in game.Upgrades.NODES:
		var center: Vector2=game.Upgrades.GRAPH_POSITIONS[node.id]
		var owned=game.owns(node.id)
		var available=game.can_unlock(node.id)
		var b=SkillNode.new()
		b.name="Upgrade_"+node.id
		b.upgrade_id=node.id
		b.rank=2 if node.tier>=4 else 1
		b.rank_font=font
		b.position=center-Vector2(36,36)
		b.size=Vector2(72,72)
		b.accent=Color(game.Upgrades.BRANCHES[node.branch].color)
		b.owned=owned
		b.unlocked=available
		b.icon_texture=skill_icons.texture(node.id)
		b.badge_texture=skill_icons.texture("check") if owned else (null if available else skill_icons.texture("lock"))
		b.tooltip_text=node.name+" · "+number(node.cost)+" 코인"
		b.pressed.connect(func():choose_upgrade(node.id))
		b.mouse_entered.connect(func():select_upgrade(node.id))
		b.focus_entered.connect(func():select_upgrade(node.id))
		tree_graph.add_child(b)
		tree_buttons.append(b)
		var caption=text(tree_graph,node.name,center+Vector2(-58,39),12,ORANGE if owned else (INK if available else Color("73828a")),116,22)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		caption.add_theme_color_override("font_outline_color",Color("141d23"))
		caption.add_theme_constant_override("outline_size",0)
	text(p,"● 구매 완료",Vector2(28,646),12,ORANGE,145,22)
	text(p,"● 구매 가능",Vector2(174,646),12,INK,145,22)
	text(p,"○ 잠금",Vector2(320,646),12,Color("75848c"),145,22)
	button(p,"기초 연구 ↑",Rect2(980,646,150,24),func():tree_scroll.scroll_vertical=0)
	button(p,"심층 연구 ↓",Rect2(1140,646,174,24),func():tree_scroll.scroll_vertical=520)
	var details=panel(p,Rect2(25,677,1290,110),Color("0d151b"),4)
	tree_title=text(details,"",Vector2(17,4),20,ORANGE,1010)
	tree_description=text(details,"",Vector2(18,42),14,INK,1010,42)
	tree_description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tree_requirements=text(details,"",Vector2(18,81),11,MUTED,1020,25)
	tree_buy=button(details,"구매",Rect2(1060,25,211,60),func():
		if game.purchase_upgrade(selected_upgrade):show_shop()
	,true)
	button(p,"ESC  작업으로 돌아가기",Rect2(1018,802,296,30),close_modal)
	text(p,"휠로 트리 이동 · 심층 연구는 제설 %d%% / %d%% / %d%% 달성 시 해금" % [int(game.Upgrades.find("work_5").clear_gate*100),int(game.Upgrades.find("work_7").clear_gate*100),int(game.Upgrades.find("work_8").clear_gate*100)],Vector2(27,802),12,MUTED,960,27)
	wire_tree_navigation()
	select_upgrade(selected_upgrade)
	tree_scroll.set_deferred("scroll_vertical",tree_scroll_saved)
	for b in tree_buttons:
		if b.upgrade_id==selected_upgrade:b.grab_focus()

func wire_tree_navigation() -> void:
	var directions={"left":Vector2.LEFT,"right":Vector2.RIGHT,"top":Vector2.UP,"bottom":Vector2.DOWN}
	for b in tree_buttons:
		for side in directions:
			var direction: Vector2=directions[side]
			var nearest=null
			var score=INF
			for other in tree_buttons:
				if other==b:continue
				var delta: Vector2=other.position-b.position
				var forward=delta.dot(direction)
				if forward<=5:continue
				var candidate=forward+absf(delta.cross(direction))*3.0+delta.length()*0.1
				if candidate<score:score=candidate;nearest=other
			if nearest!=null:b.set("focus_neighbor_"+side,b.get_path_to(nearest))

func choose_upgrade(id: String) -> void:
	select_upgrade(id)
	game.story.on_node_selected(id)
	if is_instance_valid(tutorial_shop_label):tutorial_shop_label.text=game.story.shop_instruction()

func select_upgrade(id: String) -> void:
	if not is_instance_valid(tree_title):return
	selected_upgrade=id
	var node=game.Upgrades.find(id)
	if node.is_empty():return
	for b in tree_buttons:
		if is_instance_valid(b):b.selected=b.upgrade_id==id;b.queue_redraw()
	if is_instance_valid(tree_graph):tree_graph.select(id)
	tree_title.text=node.name
	tree_description.text=node.desc
	if id.begins_with("bag_") and node.tier<3:
		var before=number(int(game.tons_for_mass(game.BAG_CAPACITIES[node.tier])))
		var after=number(int(game.tons_for_mass(game.BAG_CAPACITIES[node.tier+1])))
		tree_description.text="수거 용량 %s톤 → %s톤. 융설기 왕복 횟수를 줄입니다." % [before,after]
	var requirements=[]
	for req in node.req:requirements.append(game.Upgrades.find(req).name+(" (완료)" if game.owns(req) else " (미완료)"))
	if node.get("clear_gate",0)>0:requirements.append("전체 제설 %d%% (%s)" % [int(node.clear_gate*100),"완료" if game.goal_progress()>=node.clear_gate else "미달성"])
	tree_requirements.text="선행 조건 없음" if requirements.is_empty() else "선행: "+" · ".join(requirements)
	tree_buy.disabled=not game.can_unlock(id) or game.coins<node.cost
	tree_buy.text="구매 완료" if game.owns(id) else "%s 코인 · 강화" % number(node.cost)

func confirm_new_game() -> void:
	var p=open_modal()
	text(p,"새 게임",Vector2(32,65),32,INK,520)
	text(p,"현재 제설 작업과 강화 기록을 지우고\n새로운 작업을 시작합니다.",Vector2(34,149),17,MUTED,520,100)
	button(p,"새로 시작",Rect2(33,314,524,57),func():
		game.new_game()
		close_modal()
		if not game.started:game.start_game()
		else:game.story.begin_session()
	,true)
	button(p,"돌아가기",Rect2(33,391,524,50),close_modal).grab_focus()

func show_pause() -> void:
	reset_armed = false
	var p = open_modal()
	text(p,"설원역 / 메뉴",Vector2(34,29),14,ORANGE,500)
	text(p,"일시 정지",Vector2(32,88),32,INK,530)
	text(p,"지금까지의 작업은 저장되었습니다.\n기차역은 당신을 기다리고 있어요.",Vector2(35,156),15,MUTED,520,90)
	button(p,"계속하기",Rect2(34,282,522,55),close_modal,true).grab_focus()
	button(p,"설정",Rect2(34,355,522,49),show_settings)
	button(p,"새로운 작업 시작",Rect2(34,421,522,49),func():
		if reset_armed: game.new_game(); close_modal();game.story.begin_session()
		else: reset_armed = true; toast("한 번 더 누르면 현재 저장을 지우고 새로 시작합니다.")
	)
	button(p,"저장하고 게임 종료",Rect2(34,487,522,49),game.quit_game)
	text(p,"설원역 0.11.0 · Godot Engine 4.7.2\n싱글 플레이 개발 빌드",Vector2(35,588),12,MUTED,520,58)

func show_settings() -> void:
	var p = open_modal(Rect2(425,70,590,760))
	text(p,"설원역 / 설정",Vector2(34,25),14,ORANGE,520)
	text(p,"작업 환경",Vector2(32,69),31,INK,520)
	text(p,"표시 기준  1920 × 1080",Vector2(34,115),12,MUTED,520,20)
	setting_slider(p,"전체 음량",142,game.settings.volume,0,1,0.05,func(v):game.settings.volume=v;game.apply_settings())
	setting_slider(p,"마우스 감도",231,game.settings.sensitivity,0.05,0.4,0.01,func(v):game.settings.sensitivity=v)
	setting_slider(p,"시야각",320,game.settings.fov,65,95,1,func(v):game.settings.fov=v;game.apply_settings())
	var full = CheckButton.new()
	full.text = "전체 화면    F11"
	full.position = Vector2(31,413)
	full.size = Vector2(520,50)
	full.add_theme_font_override("font",font)
	full.add_theme_font_size_override("font_size",16)
	full.add_theme_color_override("font_color",INK)
	full.button_pressed = game.settings.fullscreen
	full.toggled.connect(func(v):game.settings.fullscreen=v;game.apply_settings())
	p.add_child(full)
	var shadows = CheckButton.new()
	shadows.text = "그림자 표시 (끄면 성능이 개선됩니다)"
	shadows.position = Vector2(31,477)
	shadows.size = Vector2(520,50)
	shadows.add_theme_font_override("font",font)
	shadows.add_theme_font_size_override("font_size",15)
	shadows.add_theme_color_override("font_color",INK)
	shadows.button_pressed = game.settings.shadows
	shadows.toggled.connect(func(v):game.settings.shadows=v;game.apply_settings())
	p.add_child(shadows)
	text(p,"그래픽 품질",Vector2(34,548),15,INK,180)
	var quality=OptionButton.new()
	quality.position=Vector2(235,541)
	quality.size=Vector2(316,44)
	quality.add_theme_font_override("font",font)
	quality.add_theme_font_size_override("font_size",15)
	for label in ["낮음 · 성능 우선","보통","높음 · 부드러운 그림자와 반사"]:quality.add_item(label)
	quality.select(int(game.settings.get("quality",2)))
	quality.item_selected.connect(func(index):game.settings.quality=index;game.apply_settings())
	p.add_child(quality)
	var motion=CheckButton.new()
	motion.text="카메라 흔들림"
	motion.position=Vector2(31,599)
	motion.size=Vector2(520,44)
	motion.add_theme_font_override("font",font)
	motion.add_theme_font_size_override("font_size",15)
	motion.button_pressed=game.settings.get("camera_motion",true)
	motion.toggled.connect(func(value):game.settings.camera_motion=value)
	p.add_child(motion)
	button(p,"저장하고 돌아가기",Rect2(32,670,525,52),func():game.save_settings();close_modal(),true).grab_focus()

func setting_slider(p: Panel, title: String, y: int, value: float, lo: float, hi: float, step: float, cb: Callable) -> void:
	text(p,title,Vector2(34,y),15,INK,400)
	var value_label = text(p,str(snappedf(value,0.01)),Vector2(476,y),14,TEAL,100)
	var s = HSlider.new()
	s.position = Vector2(35,y+48)
	s.size = Vector2(514,20)
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.value_changed.connect(func(v):value_label.text=str(snappedf(v,0.01));cb.call(v))
	p.add_child(s)

func show_prologue() -> void:
	var p=open_modal(Rect2(315,95,810,710))
	modal_context="prologue"
	text(p,"설원선 07호 / 운행 재개 작업",Vector2(40,31),14,TEAL,730)
	text(p,"멈춘 시간표",Vector2(38,83),38,INK,730,60)
	text(p,"폭설로 철길이 끊긴 지 사흘째.\n멈춰 선 07호가 산골 마을과 도시를 다시 이을 수 있습니다.",Vector2(42,173),18,MUTED,730,90)
	text(p,"오셨어요? 정비사 하늘이에요.\n역과 열차가 눈에 묻혔지만, 아직 다시 달릴 수 있어요.\n작은 길부터 열어봐요. 장비는 제가 손볼게요.",Vector2(42,294),20,INK,730,123)
	text(p,"— 정비사 하늘",Vector2(43,423),15,TEAL,730)
	text(p,"눈 100만 톤 정리 · 시설 복구 · 마지막 열차 출발",Vector2(42,484),15,MUTED,730)
	button(p,"작업 시작",Rect2(40,551,400,56),func():game.story.accept_intro(false);close_modal(),true).grab_focus()
	button(p,"안내 없이 시작",Rect2(462,551,306,56),func():game.story.accept_intro(true);close_modal())
	text(p,"실제 행동을 완료해야 다음 실습으로 진행됩니다. M 수첩에서 다시 시작할 수 있어요.",Vector2(42,642),13,MUTED,730,31)

func show_help(tab="guide") -> void:
	var p=open_modal(Rect2(315,55,810,790))
	text(p,"설원역 / 작업 수첩",Vector2(33,24),14,ORANGE,730)
	text(p,"작은 길부터, 다시 연결하기",Vector2(31,65),29,INK,750,48)
	button(p,"작업 안내",Rect2(32,126,175,40),func():show_help("guide"),tab=="guide")
	button(p,"무전 기록",Rect2(222,126,175,40),func():show_help("radio"),tab=="radio")
	if tab=="radio":
		var scroll=ScrollContainer.new();scroll.position=Vector2(34,190);scroll.size=Vector2(744,480)
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true;p.add_child(scroll)
		var list=VBoxContainer.new();list.custom_minimum_size=Vector2(710,0);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;list.add_theme_constant_override("separation",12);scroll.add_child(list)
		for item in game.story.ENTRIES:
			if not game.story.seen.has(item.id):continue
			var heading=Label.new();heading.text="하늘 / "+item.title;heading.add_theme_font_override("font",font);heading.add_theme_font_size_override("font_size",18);heading.add_theme_color_override("font_color",paper_color(ORANGE));list.add_child(heading)
			var body=Label.new();body.text=item.body;body.add_theme_font_override("font",font);body.add_theme_font_size_override("font_size",16);body.add_theme_color_override("font_color",paper_color(INK));body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.custom_minimum_size=Vector2(700,76);list.add_child(body)
			var gap=Control.new();gap.custom_minimum_size.y=12;list.add_child(gap)
	else:
		text(p,"현장 안내 · 직접 해보며 익히기",Vector2(34,197),21,TEAL,730)
		var controls="R 스틱 시점 · L 스틱 이동 · RT 수거\nA 대화/사용 · X NPC 상점 · Y 출발 · BACK 수첩" if game.using_controller else "마우스 시점 · WASD 이동 · 좌클릭/SPACE 수거\nE 대화/사용 · B NPC 상점 · R 출발 · M 수첩"
		text(p,controls,Vector2(35,244),16,INK,730,75)
		text(p,"1. 마우스로 둘러보기를 100% 채우세요.\n2. 실제로 5m 이동하세요.\n3. 눈을 목표량만큼 직접 수거하세요.\n4. 융설기 가까이에서 E / A로 넣고 목표량을 환전하세요.\n5. 하늘과 대화한 뒤 원형 강화 노드를 직접 선택하세요.",Vector2(35,344),17,INK,730,176)
		text(p,"안내가 끝나면 오른쪽의 운행 준비 목표를 따라가세요.\n시설을 복구할 때마다 새 무전과 다음 목표가 나타납니다.",Vector2(35,531),15,MUTED,730,70)
		if game.story.tutorial_active():
			button(p,"현장 안내 건너뛰기",Rect2(34,626,350,45),func():game.story.skip_tutorial();close_modal())
		else:
			var replay=button(p,"현장 안내 다시 시작",Rect2(34,626,350,45),func():game.story.restart_tutorial();close_modal())
			replay.disabled=game.goal_progress()>=.99999
	button(p,"작업으로 돌아가기",Rect2(34,707,742,50),close_modal,true).grab_focus()

func show_ending() -> void:
	var p = open_modal()
	text(p,"제설 작업 완료",Vector2(33,28),14,ORANGE,520)
	text(p,"다시 이어진 설원선",Vector2(31,91),36,INK,540)
	text(p,"당신이 열어준 길을 따라\n산골 마을과 도시가 다시 이어졌습니다.",Vector2(34,168),17,MUTED,520,100)
	text(p,"수거한 눈",Vector2(35,315),12,MUTED,200)
	text(p,"%s t" % number(game.cleared_tons()),Vector2(35,347),26,TEAL,230)
	text(p,"복구한 시설",Vector2(242,315),12,MUTED,160)
	text(p,"3 / 3",Vector2(243,347),31,TEAL,180)
	text(p,"함께한 시간",Vector2(413,315),12,MUTED,160)
	text(p,"%d:%02d" % [int(game.elapsed)/60,int(game.elapsed)%60],Vector2(412,347),29,TEAL,160)
	text(p,"하늘: 다음에 올 때는, 승객으로 만나요.",Vector2(34,446),17,INK,520)
	button(p,"역에서 조금 더 머물기",Rect2(32,523,525,56),close_modal,true).grab_focus()
	button(p,"저장하고 종료",Rect2(32,600,525,46),game.quit_game)
