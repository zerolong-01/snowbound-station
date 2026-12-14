extends Node3D

const WorldScript = preload("res://scripts/world.gd")
const InterfaceScript = preload("res://scripts/interface.gd")
const StoryScript = preload("res://scripts/story.gd")
const FeedbackScript = preload("res://scripts/feedback.gd")
const AudioScript = preload("res://scripts/audio.gd")
const Upgrades = preload("res://scripts/upgrades.gd")
const TOOL_NAMES = ["튼튼한 눈삽","넓은 눈삽","회전식 제설기","고출력 열풍기"]
const Balance = preload("res://scripts/balance.gd")
const REPAIR_POSITIONS = [Vector3(-4,0,1.7),Vector3(18,0,12),Vector3(-7,0,-5.8)]
const REPAIR_NAMES = ["승강장 전력","선로 전환기","역사 입구"]
const REPAIR_TITLES = ["승강장 전력 복구","선로 전환기 수리","역사 입구 개방"]
const REPAIR_DIRECTIONS = ["승강장 중앙 배전반 주변 제설","열차 오른쪽 전환기 주변 제설","역사 정문 앞의 좁은 길 제설"]
const REQUIRED_CLEAR = 0.95
const GOAL_TONS = 1000000
const NPC_POSITION = Vector3(14,0,-1.8)
const BAG_CAPACITIES = [200,600,2200,6200]
const SAVE_PATH = "user://progress.json"
const SETTINGS_PATH = "user://settings.json"
const START_POS = Vector3(16,0,2)

var world
var ui
var audio
var feedback
var story
var player: Node3D
var camera: Camera3D
var overview: Camera3D
var tool: Node3D
var tool_cache={}
var tool_head: Node3D
var started = false
var suspended = false
var cinematic = false
var departed = false
var has_save = false
var using_controller = false
var test_mode = false
var coins = 0.0
var bag = 0.0
var total_collected = 0.0
var tool_level = 0
var bag_level = 0
var boots = false
var purchased = []
var stats = Balance.stats([])
var repaired = [false,false,false]
var elapsed = 0.0
var pitch = -0.2
var work_phase = 0.0
var work_cooldown = 0.0
var coin_cooldown = 0.0
var save_cooldown = 0.0
var ui_cooldown = 0.0
var cinematic_time = 0.0
var nearest = -1
var settings = {"volume":0.7,"sensitivity":0.15,"fov":78.0,"fullscreen":false,"shadows":true,"quality":2,"camera_motion":true}
var capture_args = []
var capture_time = 0.0
var mouse_grace = 0.0

func _ready() -> void:
	DisplayServer.window_set_title("설원역 · Snowbound Station")
	test_mode = "--smoke-test" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-"):capture_args.append(arg)
	_setup_inputs()
	world = WorldScript.new()
	add_child(world)
	world.build()
	player = Node3D.new()
	player.position = START_POS
	player.rotation.y = 1.9
	add_child(player)
	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 200
	camera.position.y = 2.0
	camera.rotation.x = pitch
	player.add_child(camera)
	overview = Camera3D.new()
	overview.projection = Camera3D.PROJECTION_PERSPECTIVE
	overview.fov = 57
	overview.position = Vector3(24,8.5,24)
	add_child(overview)
	overview.look_at(Vector3(-8,2.7,3))
	overview.make_current()
	audio = AudioScript.new()
	add_child(audio)
	story=StoryScript.new()
	story.game=self
	add_child(story)
	if not test_mode:
		_load_settings()
		_load_progress()
	ui = InterfaceScript.new()
	add_child(ui)
	ui.build(self)
	_build_tool()
	apply_settings()
	preload("res://scripts/equipment.gd").prewarm(self)
	world.sync_helpers(4)
	world.sync_helpers(int(stats.drone_count))
	feedback=FeedbackScript.new()
	feedback.game=self
	add_child(feedback)
	ui.update_hud()
	get_tree().auto_accept_quit = false
	if capture_args.size()>0:
		if capture_args[0].begins_with("--capture-play="):
			start_game()
			pitch = -0.15
			camera.rotation.x = pitch
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif capture_args[0].begins_with("--capture-shop="):
			start_game()
			ui.show_shop()
		elif capture_args[0].begins_with("--capture-ending="):
			start_game()
			ui.show_ending()

func _setup_inputs() -> void:
	var mappings = {"forward":[KEY_W,KEY_UP],"back":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"work":[KEY_SPACE],"interact":[KEY_E],"shop":[KEY_B,KEY_TAB],"sprint":[KEY_SHIFT],"guide":[KEY_M],"depart":[KEY_R]}
	for action in mappings:
		if not InputMap.has_action(action):InputMap.add_action(action)
		for key in mappings[action]:
			var e = InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action,e)
	var mouse = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("work",mouse)
	for item in [["interact",JOY_BUTTON_A],["shop",JOY_BUTTON_X],["sprint",JOY_BUTTON_LEFT_STICK],["depart",JOY_BUTTON_Y],["guide",JOY_BUTTON_BACK]]:
		var event = InputEventJoypadButton.new()
		event.button_index = item[1]
		InputMap.action_add_event(item[0],event)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:using_controller = true
	elif event is InputEventKey or event is InputEventMouseMotion:using_controller = false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		settings.fullscreen = not settings.fullscreen
		apply_settings()
		save_settings()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		await RenderingServer.frame_post_draw
		var picture = get_viewport().get_texture().get_image()
		var result = picture.save_png("user://screenshot.png")
		ui.toast("스크린샷을 저장했습니다." if result==OK else "스크린샷을 저장할 수 없습니다.")
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START):
		if cinematic:return
		if ui.modal.visible:ui.close_modal()
		elif started:ui.show_pause()
		return
	if not started:
		if not ui.modal.visible and event.is_action_pressed("ui_accept") and get_viewport().gui_get_focus_owner()==null:start_game()
		return
	if suspended or cinematic:return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if mouse_grace>0:return
		look_around(-event.relative*settings.sensitivity*0.01)
	if event.is_action_pressed("shop"):request_shop()
	elif event.is_action_pressed("guide"):ui.show_help("radio" if story.radio_time>0 else "guide")
	elif event.is_action_pressed("interact"):interact()
	elif event.is_action_pressed("depart"):depart()

func _process(dt: float) -> void:
	mouse_grace = maxf(0,mouse_grace-dt)
	if capture_args.size()>0:
		capture_time += dt
		if capture_time > 2.5:
			await RenderingServer.frame_post_draw
			var image = get_viewport().get_texture().get_image()
			image.save_png(capture_args[0].split("=",true,1)[1])
			get_tree().quit()
			capture_args.clear()
	if not started:
		capture_time += 0.0
		return
	if cinematic:
		cinematic_time += dt
		world.train.position.x = -3+cinematic_time*cinematic_time*0.75
		if cinematic_time > 10:
			cinematic = false
			departed = true
			story.on_departure()
			world.train.visible = false
			camera.make_current()
			ui.hud.visible = true
			_save_progress()
			ui.show_ending()
		return
	if suspended:return
	elapsed += dt
	world.npc.rotation.y = atan2(player.position.x-world.npc.position.x,player.position.z-world.npc.position.z)
	_update_helpers(dt)
	work_cooldown -= dt
	coin_cooldown -= dt
	save_cooldown += dt
	ui_cooldown += dt
	_move(dt)
	var working = Input.is_action_pressed("work") or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)>0.2
	if working and (bag < capacity()-0.01 or stats.remote_full>0):
		_work(dt)
		work_phase += dt*8
	else:work_phase = lerpf(work_phase,0.0,minf(1,dt*9))
	_melt(dt)
	_update_prompt()
	if ui_cooldown>0.12:
		story.check_ready()
		ui.update_hud()
		ui_cooldown = 0.0
	if save_cooldown>5:
		_save_progress()
		save_cooldown = 0.0

func look_around(delta: Vector2) -> void:
	var previous_aim=Vector2(player.rotation.y,pitch)
	player.rotation.y+=delta.x
	pitch=clampf(pitch+delta.y,-1.35,1.15)
	camera.rotation.x=pitch
	story.on_look(previous_aim.distance_to(Vector2(player.rotation.y,pitch)))

func _move(dt: float) -> void:
	var previous_position=player.position
	var input = Input.get_vector("left","right","forward","back")
	var stick = Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if stick.length()>0.18:input = stick.limit_length()
	var look = Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if look.length()>0.15:
		look_around(Vector2(-look.x*dt*2.0,-look.y*dt*1.6))
	var direction = player.basis*Vector3(input.x,0,input.y)
	var sprint = Input.is_action_pressed("sprint")
	var speed = stats.sprint if sprint else stats.move
	var next = player.position+direction*speed*dt
	var x_only = Vector3(next.x,player.position.y,player.position.z)
	if not world.is_blocked(x_only):player.position.x = next.x
	var z_only = Vector3(player.position.x,player.position.y,next.z)
	if not world.is_blocked(z_only):player.position.z = next.z
	player.position.y = lerpf(player.position.y,world.get_walk_height(player.position),minf(1,dt*8))
	if input.length()>0.1:world.footstep(player.position,player.rotation.y)
	story.on_walk(Vector2(player.position.x-previous_position.x,player.position.z-previous_position.z).length())

func work_target() -> Vector3:
	var origin = camera.global_position
	var direction = -camera.global_basis.z
	for step in range(4,41):
		var point = origin+direction*(step*0.15)
		var surface = world.get_snow_height(point)
		if point.y<=surface+0.05:
			point.y = surface+0.05
			return point
	var target = player.global_position-player.global_basis.z*3.2
	target.y = world.get_snow_height(target)+0.06
	return target

func _work(dt: float) -> void:
	var target = work_target()
	var radius = stats.radius
	var power = stats.power
	var gathered = clear_at(target,radius,power*dt)
	world.ring.visible = true
	world.ring.position = target+Vector3(0,0.08,0)
	world.ring.scale = Vector3.ONE*radius/1.1
	if gathered>0.001:
		feedback.collect(gathered,target,dt)
		story.on_collect(gathered)
	if tool_level==2:tool_head.rotation.z += dt*14

func clear_at(target: Vector3, radius: float, amount: float) -> float:
	var gathered = 0.0
	for tile in world.snow:
		if tile.h <= 0:continue
		var distance = Vector2(tile.x-target.x,tile.z-target.z).length()
		if distance > radius:continue
		var removed = minf(tile.h,amount/tile.density*(0.45+0.55*(1-distance/radius)))
		if (tile.h-removed)*tile.density<0.025:removed = tile.h
		if stats.remote_full<=0:removed = minf(removed,(capacity()-bag)/(8*tile.density))
		if removed<=0:break
		tile.h -= removed
		bag += removed*tile.density*8
		total_collected += removed*tile.density*8
		gathered += removed*tile.density*8
		world.update_tile(tile)
	return gathered

func credit_coins(amount: float,source="melter",origin=Vector3.ZERO) -> void:
	if amount<=0:return
	coins+=amount
	if is_instance_valid(feedback):feedback.income(amount,source,origin)

func deposit(amount: float,source="melter") -> void:
	var melted=minf(bag,maxf(0,amount))
	if melted<=0:return
	bag-=melted
	var earned=melted*coin_yield()
	credit_coins(earned,source,Vector3(9,2,-3) if source=="melter" else Vector3.ZERO)
	if is_instance_valid(feedback):feedback.deposited(melted,earned,source)
	story.on_deposit(melted)

func refresh_stats() -> void:
	stats = Balance.stats(purchased)
	world.sync_helpers(int(stats.drone_count))

func _melt(dt: float) -> void:
	if bag<=0:return
	# During field practice, conversion is an explicit physical E/A interaction.
	if story.tutorial_active() and story.step<=3:
		var in_range=Vector2(player.position.x-9,player.position.z+3).length()<stats.melt_radius
		if not in_range:story.melter_started=false
		if story.melter_started and in_range:deposit(dt*maxf(stats.melt_rate,capacity()*stats.melt_capacity_rate)*stats.melt_multiplier)
		return
	if stats.remote_full>0:
		deposit(bag,"central")
		return
	var distance = Vector2(player.position.x-9,player.position.z+3).length()
	if distance < stats.melt_radius:
		deposit(dt*maxf(stats.melt_rate,capacity()*stats.melt_capacity_rate)*stats.melt_multiplier)
	elif stats.remote_rate>0:
		deposit(dt*capacity()*stats.remote_rate,"remote")

func coin_yield() -> float:
	return Balance.PROFILE.coin_per_mass*stats.coin_multiplier

func repair_cost(index: int) -> int:
	return int(ceil(Balance.PROFILE.repair_costs[index]*stats.repair_multiplier))

func capacity() -> int:
	return int(stats.capacity)

func tons_for_mass(mass: float) -> float:
	return mass/maxf(1,world.total_mass)*GOAL_TONS

func goal_progress() -> float:
	var remaining = 0.0
	for tile in world.snow:remaining += tile.h*tile.density*8.0
	return clampf(1-remaining/world.total_mass,0,1)

func cleared_tons() -> int:
	return mini(GOAL_TONS,int(round(goal_progress()*GOAL_TONS)))

func can_use_shop() -> bool:
	return Vector2(player.position.x-NPC_POSITION.x,player.position.z-NPC_POSITION.z).length()<3.5

func request_shop() -> bool:
	if not can_use_shop():
		var distance = Vector2(player.position.x-NPC_POSITION.x,player.position.z-NPC_POSITION.z).length()
		ui.toast("업그레이드는 정비사 하늘과 대화하세요. 융설기 옆 · %dm" % int(distance))
		return false
	ui.show_shop()
	return true

func zone_progress(index: int) -> float:
	var remaining = 0.0
	var total = 0.0
	for tile in world.snow:
		if tile.zone == index:
			total += tile.max*tile.density
			remaining += tile.h*tile.density
	return 1-remaining/total if total>0 else 0.0

func _update_prompt() -> void:
	if not Input.is_action_pressed("work"):world.ring.visible = false
	nearest = -1
	var message = ""
	var tutorial_melter=story.tutorial_active() and story.step<=3 and bag>.01 and Vector2(player.position.x-9,player.position.z+3).length()<stats.melt_radius
	if tutorial_melter:
		message="A  융설기에 눈 넣기" if using_controller else "E  융설기에 눈 넣기"
	elif can_use_shop():
		nearest = 10
		message = "E  정비사 하늘과 대화\n장비 · 수거 가방 · 방한화 업그레이드"
	elif Vector2(player.position.x-9,player.position.z+3).length()<3.6:
		message = "융설기가 눈을 코인으로 바꾸고 있어요" if bag>0.1 else "융설기 · 수거한 눈을 여기로 가져오세요"
		if story.tutorial_active() and story.step<=3 and bag>.01:
			message="A  융설기에 눈 넣기" if using_controller else "E  융설기에 눈 넣기"
	else:
		var i=current_repair_index()
		if i<3:
			var p=REPAIR_POSITIONS[i]
			if Vector2(player.position.x-p.x,player.position.z-p.z).length()<3:
				nearest=i
				if zone_progress(i)>=REQUIRED_CLEAR:message="E  %s 복구 · %d 코인" % [REPAIR_NAMES[i],repair_cost(i)]
				else:message="%s 주변의 눈을 95%% 이상 치워주세요\n현재 %d%%" % [REPAIR_NAMES[i],int(zone_progress(i)*100)]
	ui.prompt.text = message
	ui.prompt.visible = message!=""

func interact() -> void:
	if story.request_melting():return
	if nearest==10:request_shop()
	elif nearest>=0 and nearest<3:repair(nearest)
	elif repaired.count(true)==3 and not departed:depart()

func current_repair_index() -> int:
	for i in range(3):
		if not repaired[i]:return i
	return 3

func sync_objective_markers() -> void:
	var stage=current_repair_index()
	for i in range(3):world.markers[i+2].visible=i==stage and not departed and not story.tutorial_active()

func repair(index: int) -> bool:
	if index<0 or index>=3:return false
	if repaired[index]:return false
	if index!=current_repair_index():
		ui.toast("현재 목표인 %s부터 완료해주세요." % REPAIR_TITLES[current_repair_index()])
		return false
	if zone_progress(index)<REQUIRED_CLEAR:
		ui.toast("주변 구역의 눈을 95% 이상 치워주세요.")
		return false
	if coins<repair_cost(index):
		ui.toast("수리비가 부족해요. 융설기에서 눈을 코인으로 바꿔주세요.")
		return false
	coins -= repair_cost(index)
	repaired[index] = true
	# The restoration crew takes care of the last fragments, preventing pixel hunting.
	for tile in world.snow:
		if tile.zone == index:
			total_collected += tile.h*tile.density*8
			tile.h = 0.0
			world.update_tile(tile)
	world.set_repaired(index)
	story.on_repair(index)
	audio.play("repair")
	var next=current_repair_index()
	sync_objective_markers()
	ui.toast(REPAIR_NAMES[index]+" 복구 완료!\n"+("다음 목표 · "+REPAIR_TITLES[next] if next<3 else "운행 준비 완료 · 마지막 제설을 마무리하세요."))
	_save_progress()
	ui.update_hud()
	return true

func buy_tool() -> bool:
	if tool_level>=3:return false
	return purchase_upgrade("tool_"+str(tool_level+1))

func buy_bag() -> bool:
	if bag_level>=3:return false
	return purchase_upgrade("bag_"+str(bag_level+1))

func buy_boots() -> bool:
	return purchase_upgrade("move_1")

func owns(id: String) -> bool:
	return purchased.has(id)

func can_unlock(id: String) -> bool:
	var node = Upgrades.find(id)
	if node.is_empty() or owns(id):return false
	for requirement in node.req:
		if not owns(requirement):return false
	if goal_progress()+0.000001<float(node.get("clear_gate",0)):return false
	return true

func purchase_upgrade(id: String) -> bool:
	if not can_use_shop() or not can_unlock(id):return false
	var node = Upgrades.find(id)
	if coins<node.cost:return false
	coins-=node.cost
	purchased.append(id)
	var previous_tool = tool_level
	tool_level = int(owns("tool_1"))+int(owns("tool_2"))+int(owns("tool_3"))
	bag_level = int(owns("bag_1"))+int(owns("bag_2"))+int(owns("bag_3"))
	boots = owns("move_1")
	if previous_tool!=tool_level:_build_tool()
	refresh_stats()
	audio.play("upgrade")
	story.on_upgrade()
	ui.toast(node.name+" 강화 완료")
	_save_progress()
	ui.update_hud()
	return true

func _update_helpers(dt: float) -> void:
	var count = int(stats.drone_count)
	if count==0:return
	var chosen = []
	for index in range(count):
		var drone = world.helpers[index]
		var best = {}
		var score = INF
		for tile in world.snow:
			if tile.h<=0 or chosen.has(tile.i):continue
			if Vector2(tile.x-player.position.x,tile.z-player.position.z).length()>stats.drone_range:continue
			var distance = Vector2(tile.x-drone.position.x,tile.z-drone.position.z).length()
			if distance<score:best=tile;score=distance
		if best.is_empty():continue
		chosen.append(best.i)
		var destination = Vector3(best.x,world.get_snow_height(Vector3(best.x,0,best.z))+0.85,best.z)
		drone.position = drone.position.move_toward(destination,dt*stats.drone_speed)
		drone.rotation.y += dt*0.3
		if Vector2(drone.position.x-best.x,drone.position.z-best.z).length()>1.8:continue
		var radius = stats.drone_radius
		var power = stats.drone_power
		var drone_income=0.0
		for tile in world.snow:
			if tile.h<=0 or Vector2(tile.x-best.x,tile.z-best.z).length()>radius:continue
			var removed = minf(tile.h,power*dt/tile.density)
			tile.h-=removed
			total_collected+=removed*tile.density*8
			drone_income+=removed*tile.density*8*coin_yield()*stats.drone_yield
			world.update_tile(tile)
		credit_coins(drone_income,"drone",drone.position)

func _build_tool() -> void:
	preload("res://scripts/equipment.gd").build(self)

func start_game() -> void:
	if started:return
	started = true
	suspended = false
	ui.title_scene.deactivate()
	ui.intro.visible = false
	ui.hud.visible = true
	ui.update_hud()
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_grace = 0.3
	story.begin_session()

func suspend() -> void:
	suspended = true
	world.ring.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_save_progress()

func unsuspend() -> void:
	suspended = false
	if started:Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_grace = 0.3

func depart() -> void:
	if repaired.count(true)!=3 or departed or cinematic:return
	if goal_progress()<0.99999:
		ui.toast("아직 %d톤의 눈이 남았어요. 100만 톤 제설을 마무리해주세요." % (GOAL_TONS-cleared_tons()))
		return
	cinematic = true
	suspended = false
	cinematic_time = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.hud.visible = false
	ui.modal.visible = false
	overview.projection = Camera3D.PROJECTION_PERSPECTIVE
	overview.fov = 61
	overview.position = Vector3(28,13,28)
	overview.look_at(Vector3(-4,1,7))
	overview.make_current()
	audio.play("whistle",-3)

func new_game() -> void:
	if is_instance_valid(feedback):feedback.reset()
	for marker in world.markers:marker.visible=true
	coins = 0
	bag = 0
	total_collected = 0
	tool_level = 0
	bag_level = 0
	boots = false
	purchased = []
	world.clear_footprints()
	refresh_stats()
	repaired = [false,false,false]
	departed = false
	elapsed = 0
	player.position = START_POS
	player.rotation.y = 1.9
	pitch = -0.2
	camera.rotation.x = pitch
	for tile in world.snow:
		tile.h = tile.max
		world.update_tile(tile)
	for l in world.lamps:l.light_energy = 0
	for glass in world.station_glass:glass.material_override = world.material("91b5bd")
	world.markers[2].text = "전력 배전반"
	world.markers[3].text = "선로 전환기"
	world.markers[4].text = "역사 입구"
	world.train.position.x = -3
	world.train.visible = true
	_build_tool()
	camera.make_current()
	ui.hud.visible = true
	story.reset_new()
	ui.selected_upgrade="tool_1"
	ui.tree_scroll_saved=0
	ui.sync_currency()
	ui.update_hud()
	_save_progress()

func progress_data() -> Dictionary:
	var health = []
	for tile in world.snow:health.append(tile.h)
	return {"version":3,"onboarding":story.state(),"map_version":2,"balance_version":Balance.PROFILE.version,"health":health,"coins":coins,"bag":bag,"total_collected":total_collected,"tool_level":tool_level,"bag_level":bag_level,"boots":boots,"purchased":purchased,"repaired":repaired,"elapsed":elapsed,"departed":departed,"player":[player.position.x,player.position.z,player.rotation.y,pitch]}

func _write_json(path: String, data: Dictionary) -> bool:
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:return false
	file.store_string(JSON.stringify(data))
	file.flush()
	file.close()
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func _save_progress() -> void:
	if not started or test_mode or capture_args.size()>0:return
	if not _write_json(SAVE_PATH,progress_data()):
		if is_instance_valid(ui):ui.toast("저장 공간에 쓸 수 없습니다. 폴더 권한을 확인해주세요.")

func _load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):return
	var file = FileAccess.open(SAVE_PATH,FileAccess.READ)
	if file==null:return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or parsed.get("version",0)!=3:return
	if not parsed.get("health") is Array:return
	if parsed.health.size()!=world.snow.size() and parsed.health.size()!=world.LEGACY_SNOW_COUNT:return
	if parsed.health.size()==world.LEGACY_SNOW_COUNT and not FileAccess.file_exists("user://progress-before-map-v0.14.json"):
		_write_json("user://progress-before-map-v0.14.json",parsed)
	apply_progress(parsed)
	has_save = true

func apply_progress(data: Dictionary) -> void:
	coins = maxf(0,float(data.get("coins",0)))
	tool_level = clampi(int(data.get("tool_level",0)),0,3)
	bag_level = clampi(int(data.get("bag_level",0)),0,3)
	boots = bool(data.get("boots",false))
	purchased=[]
	var saved_upgrades=data.get("purchased",[])
	if saved_upgrades is Array:
		for id in saved_upgrades:
			if id is String and not Upgrades.find(id).is_empty() and not purchased.has(id):purchased.append(id)
	for i in range(tool_level):
		if not owns("tool_"+str(i+1)):purchased.append("tool_"+str(i+1))
	for i in range(bag_level):
		if not owns("bag_"+str(i+1)):purchased.append("bag_"+str(i+1))
	if boots and not owns("move_1"):purchased.append("move_1")
	refresh_stats()
	bag = clampf(float(data.get("bag",0)),0,capacity())
	total_collected = maxf(0,float(data.get("total_collected",0)))
	elapsed = maxf(0,float(data.get("elapsed",0)))
	departed = bool(data.get("departed",false))
	var saved_count=data.health.size()
	var legacy_remaining=0.0
	for i in range(mini(saved_count,world.snow.size())):
		world.snow[i].h=clampf(float(data.health[i]),0,world.snow[i].max)
		if i<world.LEGACY_SNOW_COUNT:legacy_remaining+=world.snow[i].h*world.snow[i].density*8
		world.update_tile(world.snow[i])
	if saved_count==world.LEGACY_SNOW_COUNT:
		# Preserve every old cell and the overall cleared percentage in the new area.
		var ratio=clampf(legacy_remaining/maxf(1,world.legacy_total_mass),0,1)
		if departed:ratio=0
		for i in range(world.LEGACY_SNOW_COUNT,world.snow.size()):
			world.snow[i].h=world.snow[i].max*ratio;world.update_tile(world.snow[i])

	var repair_data = data.get("repaired",[false,false,false])
	if repair_data is Array and repair_data.size()==3:
		for i in range(3):
			repaired[i] = bool(repair_data[i])
			if repaired[i]:world.set_repaired(i)
	var pos = data.get("player",[])
	if pos is Array and pos.size()==4:
		var point = Vector3(float(pos[0]),0,float(pos[1]))
		if not world.is_blocked(point):player.position = point
		player.position.y=world.get_walk_height(player.position)
		player.rotation.y = float(pos[2])
		pitch = clampf(float(pos[3]),-1.35,1.15)
		camera.rotation.x = pitch
	if departed:world.train.visible = false;world.train.position.x = 90
	else:world.train.visible=true;world.train.position.x=-3
	story.load_state(data.get("onboarding",null))

func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):return
	var file = FileAccess.open(SETTINGS_PATH,FileAccess.READ)
	if file==null:return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:return
	settings.volume = clampf(float(parsed.get("volume",0.7)),0,1)
	settings.sensitivity = clampf(float(parsed.get("sensitivity",0.15)),0.05,0.4)
	settings.fov = clampf(float(parsed.get("fov",78)),65,95)
	settings.fullscreen = bool(parsed.get("fullscreen",false))
	settings.shadows = bool(parsed.get("shadows",true))
	settings.quality = clampi(int(parsed.get("quality",2)),0,2)
	settings.camera_motion=bool(parsed.get("camera_motion",true))

func save_settings() -> void:
	if not test_mode and capture_args.size()==0:_write_json(SETTINGS_PATH,settings)

func apply_settings() -> void:
	camera.fov = settings.fov
	world.sun.shadow_enabled = settings.shadows
	var quality=int(settings.get("quality",2))
	world.environment.ssao_enabled=quality>=1
	world.environment.ssil_enabled=quality>=2
	world.environment.glow_enabled=quality>=1
	get_viewport().msaa_3d=Viewport.MSAA_4X if quality==2 else (Viewport.MSAA_2X if quality==1 else Viewport.MSAA_DISABLED)
	get_viewport().use_taa=quality==2
	world.sun.directional_shadow_max_distance=110 if quality>=1 else 55
	if is_instance_valid(ui) and is_instance_valid(ui.title_scene):ui.title_scene.apply_quality(settings)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.0001,settings.volume)))
	if not test_mode and capture_args.size()==0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func quit_game() -> void:
	_save_progress()
	suspended=true
	save_settings()
	audio.shutdown()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if started and not suspended and not cinematic and capture_args.size()==0 and not test_mode and is_instance_valid(ui):ui.show_pause()
