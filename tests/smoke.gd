extends SceneTree

var failures = []

func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ")+label)
	if not condition:failures.append(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/main.gd").new()
	root.add_child(game)
	game.test_mode = true
	check(ProjectSettings.get_setting("display/window/size/viewport_width")==1920 and ProjectSettings.get_setting("display/window/size/viewport_height")==1080,"default design resolution is full HD 1920x1080")
	var original_health=game.progress_data().health.duplicate()
	check(game.ui.intro.has_node("Station3D") and game.ui.title_scene.camera.current,"title uses a live 3D railway camera")
	check(game.ui.title_scene.viewport.world_3d!=game.world.get_world_3d() and game.ui.title_scene.stage_world.snow.is_empty(),"3D title has an independent world with no campaign snow tiles")
	check(game.progress_data().health==original_health,"title scenery never changes saved campaign snow")
	game.start_game()
	check(game.suspended and game.ui.modal_context=="prologue","fresh campaign opens the short story before field work")
	game.story.skip_tutorial();game.ui.close_modal()
	check(game.progress_data().health==original_health,"starting play keeps exact campaign state")
	check(not root.disable_3d and game.ui.title_scene.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"starting play stops title rendering and restores the gameplay viewport")
	check(game.current_repair_index()==0 and game.ui.mission_title.text==game.REPAIR_TITLES[0],"new campaign shows only the first restoration goal")
	check(game.world.markers[2].visible and not game.world.markers[3].visible and not game.world.markers[4].visible,"only the current facility marker is visible")
	game.set_process(false)
	check(game.world.snow.size()>500,"3D world and finite snow field")
	check(game.world.snow_mesh.mesh.get_surface_count()==1,"continuous snow surface generated")
	check(game.world.get_snow_height(Vector3(-7,0,8))>5,"train starts buried beneath deep snow")
	check(abs(game.world.legacy_total_mass-28344515.3741847)<0.1 and game.world.snow.size()>4500,"expanded field preserves every original cell and its legacy work")
	check(game.player.scale==Vector3.ONE and game.world.npc.scale==Vector3.ONE and game.camera.position.y==2 and game.Balance.PROFILE.base_stats.move==4.6,"map expansion preserves human scale, camera height and base movement speed")
	check(not game.world.is_blocked(Vector3(47,0,27)) and game.world.is_blocked(Vector3(58,0,27)),"expanded yard is reachable and the new perimeter still blocks escape")
	check(game.world.get_snow_height(Vector3(36,0,-2))>3 and game.world.get_snow_height(Vector3(-36,0,16))>3,"large outer drift regions contain actual collectible snow")
	check(game.world.environment.sky!=null and game.world.environment.ssao_enabled,"sky lighting and contact shading configured")
	check(game.world.get_node("SnowFirForest").multimesh.instance_count>=100,"forest uses instanced detailed fir trees")
	var tree_groups=0
	for child in game.world.get_children():
		if child.has_meta("scenery_tree_group"):tree_groups+=1
	check(tree_groups==4 and game.world.has_node("RailTunnelWest") and game.world.has_node("RailTunnelEast"),"valley includes mixed tree silhouettes and rail landmarks")
	check(game.ui.coins_label.get_parent().get_meta("paper_ui",false) and game.ui.bag_label.get_parent().get_meta("paper_ui",false),"coins and backpack use clear paper resource cards")
	check(game.ui.bag_bar.size.y>=18 and game.ui.bag_label.get_theme_font_size("font_size")>=23,"backpack uses a thick gauge and large amount text")
	check(game.ui.hud.get_node("Goal").anchor_right==1 and game.ui.hud.get_node("Bag").anchor_left==0,"resource cards follow the requested top-left and top-right layout")
	check(game.world.static_batch_count>0,"static scenery is combined into material batches")
	var snow_vertices=0
	for chunk in game.world.snow_chunks.values():
		if chunk.node.mesh.get_surface_count()>0:snow_vertices+=chunk.node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	check(game.world.snow_chunks.size()>12 and snow_vertices>game.world.snow.size()*12,"snow surface is subdivided and updated in spatial chunks")
	check(is_equal_approx(game.world.get_snow_height(Vector3(-58,0,-42)),0.18),"snow field boundaries taper to ground")
	check(game.world.material("687781").metallic>0.7 and game.world.material("b7a082").metallic==0,"metal and timber use distinct physical finishes")
	check(game.tool_cache.size()==4 and game.tool_cache[0].root.visible and not game.tool_cache[3].root.visible,"all four detailed tools are cached with only active one visible")
	game.settings.quality=0
	game.apply_settings()
	check(not game.world.environment.ssao_enabled and not root.use_taa,"performance quality reduces expensive effects")
	game.settings.quality=2
	game.apply_settings()
	check(game.world.environment.ssao_enabled and root.use_taa,"high quality restores temporal smoothing and contact shading")
	game.world.footstep(Vector3(-7,0,8),0)
	check(game.world.footprint_marks.size()==1,"walking on snow creates a surface footprint")
	check(game.cleared_tons()==0 and game.GOAL_TONS==1000000,"1000000 ton objective starts at zero")
	check(not game.request_shop(),"upgrades cannot be opened away from NPC")
	var tile = game.world.snow[0]
	var before = tile.h
	var mass_before=game.goal_progress()*game.world.total_mass
	game.clear_at(Vector3(tile.x,0,tile.z),1.1,1.0)
	check(tile.h<before and game.bag>0,"shoveling removes snow and fills the bag")
	check(is_equal_approx((before-tile.h)*tile.density*8,game.bag),"dense snow removal and bag mass agree")
	check(abs(game.goal_progress()*game.world.total_mass-mass_before-game.bag)<0.001,"global objective tracks actual weighted removal")
	game.bag = game.capacity()-0.1
	game.clear_at(Vector3(tile.x,0,tile.z),4.0,20.0)
	check(game.bag<=game.capacity()+0.0001,"capacity never overflows")
	var bag_before = game.bag
	var coins_before = game.coins
	game.deposit(40)
	check(is_equal_approx(game.bag,bag_before-40) and is_equal_approx(game.coins,coins_before+40*game.coin_yield()),"melting converts mass to coins exactly")
	game.coins = 0
	check(not game.buy_tool() and game.tool_level==0,"cannot purchase without coins")
	game.coins = 1000000
	check(not game.buy_tool(),"purchases require NPC proximity")
	game.player.position = game.NPC_POSITION+Vector3(0,0,2)
	check(game.buy_tool() and game.tool_level==1,"tool upgrade purchases correctly")
	check(game.buy_tool() and game.buy_tool() and game.tool_level==3,"all four tools available")
	check(not game.buy_tool(),"maximum tool tier protected")
	check(game.buy_bag() and game.capacity()==600,"bag upgrade increases capacity")
	check(game.buy_boots() and game.boots,"boots upgrade")
	check(game.Upgrades.NODES.size()==48,"48 upgrade nodes across six branches")
	var children={}
	var merge_count=0
	var edge_count=0
	for node in game.Upgrades.NODES:
		if node.req.size()>1:merge_count+=1
		for parent in node.req:
			children[parent]=children.get(parent,0)+1
			edge_count+=1
	var fork_count=0
	for count in children.values():
		if count>1:fork_count+=1
	check(fork_count>=4 and merge_count>=4,"upgrade graph has real forks and multi-parent merges")
	check(not game.purchase_upgrade("tool_4"),"cross-branch prerequisite blocks final nozzle")
	game.coins=10000000
	check(game.purchase_upgrade("work_1") and game.can_unlock("work_2") and game.can_unlock("work_3"),"root unlocks two independent upgrade paths")
	check(game.purchase_upgrade("work_3") and not game.owns("work_2") and not game.can_unlock("work_4"),"one path can be bought without its sibling; merge stays locked")
	check(game.purchase_upgrade("work_2") and game.can_unlock("work_4"),"both paths unlock their merged upgrade")
	check(game.purchase_upgrade("eco_1"),"economic upgrade can be purchased")
	game.bag=20
	var economy_before=game.coins
	game.deposit(20)
	check(is_equal_approx(game.coins-economy_before,20*game.Balance.PROFILE.coin_per_mass*1.15),"heat recovery increases real deposit income")
	# Research is locked by real cleared mass, never a timer.
	check(not game.can_unlock("work_5"),"advanced research requires the clearance milestone")
	for snow in game.world.snow:snow.h=snow.max*0.3
	check(game.goal_progress()>0.69,"clearance is weighted by compacted snow work")
	var remaining=48
	for iteration in range(4):
		for node in game.Upgrades.NODES:
			if game.can_unlock(node.id):game.purchase_upgrade(node.id)
		remaining=48-game.purchased.size()
	check(remaining==0,"entire prerequisite graph is reachable")
	var duplicate_before=game.coins
	check(not game.purchase_upgrade("eco_1") and is_equal_approx(game.coins,duplicate_before),"owned upgrades cannot charge twice")
	check(game.repair_cost(0)==int(ceil(game.Balance.PROFILE.repair_costs[0]*0.7)),"repair discount changes actual facility cost")
	check(game.stats.power>game.Balance.stats([]).power*50,"advanced research compounds manual power")
	check(game.stats.radius>6 and game.capacity()>20000,"advanced area and compressed capacity apply")
	game.bag=game.capacity()
	game.player.position=Vector3(-20,0,12)
	var remote_coins=game.coins
	game._melt(0.1)
	check(game.bag==0 and game.coins>remote_coins,"central melting converts a full bag away from heater")
	var reverse=game.purchased.duplicate()
	reverse.reverse()
	check(game.Balance.stats(reverse)==game.stats,"upgrade effects are independent of purchase order")
	var snow_before=game.goal_progress()
	for step in range(12):game._update_helpers(0.5)
	check(game.goal_progress()>snow_before and game.world.helpers.size()==4,"four drone models actually remove snow")
	check(game.world.rounded_box(Vector3.ONE).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()>36,"models use rounded geometry")
	check(not game.repair(0),"restoration requires sufficient clearance")
	check(game.world.is_blocked(Vector3(-8,0,-11)),"station walls block movement")
	check(not game.world.is_blocked(Vector3(6,0,0)),"starting position is accessible")
	# Clearing ahead is allowed, but future repairs and markers stay locked.
	for snow in game.world.snow:
		if snow.zone==1:snow.h=0.0;game.world.update_tile(snow)
	var sequence_coins=game.coins
	check(not game.repair(1) and game.coins==sequence_coins and not game.repaired[1],"future repair cannot skip the current goal or spend coins")
	check(game.current_repair_index()==0 and game.zone_progress(1)==1,"clearing a future zone keeps its progress without advancing the stage")
	game.player.position=game.REPAIR_POSITIONS[1]
	game._update_prompt()
	check(game.nearest!=1,"future facility has no active repair interaction")
	check(not game.repair(-1) and not game.repair(3),"invalid repair indices cannot alter the sequence")
	for zone in range(3):
		for snow in game.world.snow:
			if snow.zone==zone:snow.h=0.0;game.world.update_tile(snow)
		check(is_equal_approx(game.zone_progress(zone),1),"zone %d clear progress" % zone)
		check(game.repair(zone),"zone %d restoration" % zone)
		check(game.current_repair_index()==zone+1 and game.ui.mission_title.text==(game.REPAIR_TITLES[zone+1] if zone<2 else "마지막 열차 출발"),"restoring zone %d immediately reveals exactly the next objective" % zone)
		var active_markers=0
		for i in range(3):
			if game.world.markers[i+2].visible:active_markers+=1
		check(active_markers==(1 if zone<2 else 0),"restoration marker advances with zone %d" % zone)
	check(game.repaired.count(true)==3,"all three facilities restored")
	check(game.ui.departure_button.visible and game.ui.departure_button.disabled,"completing facility stages reveals the final snow-clearance objective")
	game.depart()
	check(not game.cinematic,"departure requires global snow target too")
	for snow in game.world.snow:
		snow.h=0.0
		game.world.update_tile(snow)
	var remnant=game.world.snow[0]
	remnant.h=.002
	check(game.world.get_snow_height(Vector3(remnant.x,0,remnant.z))>.20,"isolated small snow remnants stay visibly above cleared ground")
	remnant.h=0
	check(game.cleared_tons()==1000000,"cleared snow reaches exactly 1000000 tons")
	var snapshot = game.progress_data()
	var old_coins = game.coins
	game.coins = 0
	game.tool_level = 0
	game.apply_progress(snapshot)
	check(is_equal_approx(game.coins,old_coins) and game.tool_level==3,"save data restores currency and tools")
	var legacy=snapshot.duplicate(true)
	legacy.erase("balance_version")
	legacy.purchased=[]
	for node in game.Upgrades.NODES:
		if node.tier<4:legacy.purchased.append(node.id)
	game.apply_progress(legacy)
	check(game.purchased.size()==24 and game.capacity()==6200 and game.tool_level==3,"v0.4 save preserves all original upgrades without resetting snow")
	game.apply_progress(snapshot)
	# Isolate test writes from the player's save folder and its OS permission requirements.
	var path = "res://tests/smoke-test.json"
	check(game._write_json(path,snapshot),"atomic save writes successfully")
	var loaded = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(loaded is Dictionary and loaded.health.size()==game.world.snow.size(),"save file round trip")
	DirAccess.remove_absolute(path)
	game.depart()
	check(game.cinematic,"departure gated behind restoration")
	game._process(10.1)
	check(game.departed and game.ui.modal.visible,"train departure reaches ending")
	game.new_game()
	check(game.world.footprint_marks.is_empty(),"new game clears temporary snow footprints")
	check(game.coins==0 and game.tool_level==0 and not game.departed and game.repaired.count(true)==0,"new game resets progress")
	game.player.position = game.NPC_POSITION+Vector3(0,0,2)
	game.ui.show_shop()
	check(game.suspended and game.ui.modal.visible,"shop pauses play")
	check(game.ui.tree_buttons.size()==48,"connected skill tree displays all 48 nodes")
	check(game.ui.tree_scroll!=null and game.ui.tree_graph.custom_minimum_size.y>1000,"expanded tree scrolls through basic and advanced nodes")
	check(game.ui.tree_graph.edges.size()==edge_count,"every drawn graph connection is a real prerequisite")
	var icons_valid=true
	var circles_valid=true
	for b in game.ui.tree_buttons:
		icons_valid=icons_valid and b.icon_texture!=null and b.icon_texture.get_width()==96
		circles_valid=circles_valid and b.text.is_empty() and b._has_point(Vector2(36,36)) and not b._has_point(Vector2.ZERO)
	check(icons_valid,"48 upgrade icons render successfully")
	check(circles_valid,"nodes use circular icon hit regions, not rectangular cards")
	game.ui.select_upgrade("work_4")
	check(game.ui.tree_graph.ancestry.has("work_2") and game.ui.tree_graph.ancestry.has("work_3") and game.ui.tree_graph.ancestry.has("work_1"),"selecting a merged node highlights both prerequisite paths")
	game.ui.close_modal()
	check(not game.suspended,"closing shop resumes play")
	game.ui.show_settings()
	check(game.ui.modal.visible,"settings screen opens")
	game.ui.close_modal()
	# Feedback must never change economy, and remote income must not light a distant furnace.
	game.feedback.reset()
	game.bag=120
	game.coins=0
	game.deposit(40,"remote")
	check(is_equal_approx(game.coins,40*game.coin_yield()) and game.feedback.melt_time==0,"remote income credits exactly once without activating the local furnace")
	var credited=game.coins
	game.feedback.flush_income()
	check(game.coins==credited and game.feedback.earned_pending==0,"income animation never adds currency a second time")
	game.deposit(0);game.deposit(-20)
	check(game.coins==credited and game.bag==80,"empty and negative deposits cannot trigger a reward")
	game.deposit(40)
	check(game.feedback.melt_time>0 and game.feedback.event_counts.melter>0,"physical melting starts furnace and snow-transfer feedback")
	game.feedback._process(.01)
	check(game.feedback.steam.emitting and game.feedback.furnace_light.light_energy>0,"working melter emits steam and warm light")
	game.feedback.reset()
	game.player.position=game.START_POS
	game.player.rotation.y=1.9
	game.camera.rotation.x=-.7
	game.bag=0
	var impacts=game.feedback.event_counts.collect
	game._work(.1)
	check(game.bag>0 and game.feedback.event_counts.collect>impacts,"actual snow collection creates impact and gathering feedback")
	game.bag=game.capacity()
	impacts=game.feedback.event_counts.collect
	game.feedback.impact_cooldown=0
	game._work(.1)
	check(game.feedback.event_counts.collect==impacts,"full bag produces no false collection impact")
	game.settings.camera_motion=false
	game.feedback._process(.01)
	check(game.camera.position==Vector3(0,2,0) and game.camera.rotation.z==0 and is_equal_approx(game.camera.rotation.x,-.7),"camera motion can be disabled without changing aim")
	game.settings.camera_motion=true
	game.tool_level=3;game.bag=0;game.feedback.impact_cooldown=0
	game._work(.1);game.feedback._process(.01)
	check(game.feedback.heat_steam.emitting,"thermal tool emits local vapor only while collecting actual snow")
	game.feedback.emit_flow(Vector3.ZERO,Vector3.ONE,200)
	for i in range(30):game.feedback.overlay.gain(10,Vector2(600,500))
	check(game.feedback.motes.size()==72 and game.feedback.overlay.coins.size()<=18 and game.feedback.overlay.pops.size()==10,"sustained effects reuse bounded particle and popup pools")
	var audio_ok=true
	for kind in game.audio.streams:
		var sound=game.audio.streams[kind]
		var peak=0
		for i in range(0,sound.data.size(),2):peak=maxi(peak,absi(sound.data.decode_s16(i)))
		audio_ok=audio_ok and peak>1000 and peak<19000 and sound.data.decode_s16(0)==0 and sound.data.decode_s16(sound.data.size()-2)==0
	check(audio_ok,"all sound effects have useful signal, bounded peaks and click-free endpoints")
	check(game.audio.snow_variants.shovel.size()==4 and game.audio.snow_variants.crunch.size()==3 and game.audio.snow_variants.pickup.size()==3,"snow foley loads ten original soft variations")
	check(game.audio.streams.shovel.data.size()>44100 and game.audio.streams.shovel.loop_mode==AudioStreamWAV.LOOP_DISABLED,"shovel foley has a rounded full stroke rather than a sharp repeated click")
	for i in range(8):game.audio.play("shovel",0)
	var snow_voices=0;var quiet_snow=true
	for voice in game.audio.voices:
		if voice.playing and voice.get_meta("snow",false):snow_voices+=1;quiet_snow=quiet_snow and voice.volume_db<=-12
	check(snow_voices<=2 and quiet_snow,"continuous digging caps snow overlap and protects the intended gain ceiling")
	game.new_game()
	check(game.feedback.earned_pending==0 and game.feedback.melt_time==0 and game.ui.shown_coins==0,"new campaign clears transient effects and displayed currency")
	var before_migration=game.progress_data()
	var small_map_save=before_migration.duplicate(true)
	small_map_save.health=small_map_save.health.slice(0,game.world.LEGACY_SNOW_COUNT)
	for i in range(small_map_save.health.size()):small_map_save.health[i]*=.55
	small_map_save.coins=873;small_map_save.erase("map_version")
	game.apply_progress(small_map_save)
	check(absf(game.goal_progress()-.45)<.00001 and game.coins==873,"small-map saves preserve their exact cleared percentage and wallet in the larger map")
	var original_cells_ok=true
	for i in range(game.world.LEGACY_SNOW_COUNT):original_cells_ok=original_cells_ok and is_equal_approx(game.world.snow[i].h,small_map_save.health[i])
	check(original_cells_ok and game.progress_data().health.size()==game.world.snow.size() and game.progress_data().map_version==2,"migration keeps all old cell heights and writes the complete expanded layout")
	for i in range(small_map_save.health.size()):small_map_save.health[i]=0
	small_map_save.departed=true;game.apply_progress(small_map_save)
	check(game.goal_progress()>=.99999 and game.departed,"completed small-map saves remain completed with no new forced cleanup")
	game.apply_progress(before_migration)
	var old_sequence=game.progress_data()
	old_sequence.repaired=[false,true,false]
	old_sequence.coins=873
	game.apply_progress(old_sequence);game.ui.update_hud()
	check(game.current_repair_index()==0 and game.repaired[1] and game.coins==873 and game.progress_data().health==old_sequence.health,"older saves preserve out-of-order repairs, snow and currency")
	game.repaired[0]=true;game.ui.update_hud()
	check(game.current_repair_index()==2 and game.ui.mission_title.text==game.REPAIR_TITLES[2],"older completed facilities are skipped when the current goal is completed")
	game.new_game()
	check(game.current_repair_index()==0 and game.ui.mission_title.text==game.REPAIR_TITLES[0] and game.world.markers[2].visible and not game.world.markers[3].visible,"new game resets the sequential objective and its marker")
	# Exercise onboarding through the game's real input, collection, deposit and shop paths.
	game.new_game();game.story.begin_session()
	check(game.suspended and game.ui.modal_context=="prologue","new game can show the opening story again")
	game.ui.close_modal()
	check(game.story.intro_seen and game.story.step==0 and not game.suspended,"dismissing the opening story begins the first lesson")
	check(not game.ui.mission_group.visible and not game.world.markers[2].visible,"field guide has priority over later restoration goals")
	game.story._process(30)
	check(game.story.step==0,"tutorial never advances from elapsed time alone")
	game.mouse_grace=0
	game.look_around(Vector2(-.05,0))
	check(game.story.step==0 and game.story.completion_left==0,"tiny cursor movement does not dismiss the look task")
	game.suspend();game.look_around(Vector2(-1,0));game.story.on_walk(100)
	check(game.story.looked<game.story.LOOK_GOAL,"menu or paused input cannot complete a practice task")
	game.unsuspend()
	for i in range(3):game.look_around(Vector2(-.3,0))
	check(game.story.step==0 and game.story.completion_left>0,"successful looking shows completion before changing tasks")
	game.story.on_walk(100);game.story._process(1.1)
	check(game.story.step==1 and game.story.walked==0,"look completion cannot also satisfy the following movement task")
	Input.action_press("forward")
	for i in range(20):
		if game.story.completion_left>0:break
		game._move(.1)
	Input.action_release("forward");game.story._process(1.1)
	check(game.story.step==2 and game.story.walked>=game.story.WALK_GOAL,"actual five-metre walking completes the movement lesson")
	game.player.position=game.START_POS;game.player.rotation.y=1.9;game.pitch=-.7;game.camera.rotation.x=game.pitch
	game._work(.01)
	check(game.story.step==2 and game.story.collected>0,"snow lesson records only successful collection")
	for i in range(40):
		if game.story.completion_left>0:break
		game._work(.2)
	game.story._process(1.1)
	check(game.story.step==3 and game.bag>0,"collecting the full sample reveals the melter lesson")
	check(game.story.target().get("name","").begins_with("융설기"),"melter lesson provides a world destination and action")
	game.player.position=Vector3(22,0,15)
	var onboarding_bag=game.bag;var onboarding_coins=game.coins
	game._melt(.2)
	check(not game.story.request_melting() and game.story.step==3 and game.bag==onboarding_bag and game.coins==onboarding_coins,"being away from the melter cannot start conversion")
	game.player.position=Vector3(11,0,-.4);game._melt(.5)
	check(game.bag==onboarding_bag and game.story.step==3,"standing near the melter alone never completes its practice action")
	game._update_prompt();game.interact();game._melt(.01)
	check(game.story.step==3 and game.story.melted>0 and game.story.completion_left==0,"E starts real conversion and one tiny deposit cannot complete the sample")
	var partial_melt=game.progress_data();game.apply_progress(partial_melt)
	check(game.story.step==3 and game.story.melted>0 and not game.story.melter_started,"save reload keeps measured conversion but requires a fresh deliberate interaction")
	game._update_prompt();game.interact()
	for i in range(20):
		if game.story.completion_left>0:break
		game._melt(.1)
	game.story._process(1.1)
	check(game.story.step==4 and game.coins>onboarding_coins and game.story.seen.has("first_melt"),"converting the whole sample credits real income before the NPC task")
	check(game.story.target().get("name","")=="정비사 하늘","NPC lesson changes the guide destination")
	game._melt(.1)
	check(game.story.seen.count("first_melt")==1,"repeated melting never repeats the first-melt story")
	game.player.position=Vector3(22,0,15)
	check(not game.request_shop() and game.story.step==4,"shop lesson cannot complete away from the NPC")
	game.player.position=game.NPC_POSITION+Vector3(0,0,2)
	var lesson_wallet=game.coins
	check(game.request_shop() and game.story.step==5 and game.ui.modal.visible,"talking opens a separate interactive skill-node task")
	game.story._process(30);game.ui.select_upgrade("tool_1")
	check(game.story.step==5 and game.story.completion_left==0,"waiting, initial focus and previewing details cannot complete node selection")
	game.ui.choose_upgrade("missing")
	check(game.story.completion_left==0,"an invalid node cannot complete the skill-tree task")
	for node_button in game.ui.tree_buttons:
		if node_button.upgrade_id=="tool_1":node_button.pressed.emit();break
	check(game.story.step==5 and game.story.completion_left>0,"pressing a real icon node records the final action")
	game.story._process(1.1)
	check(game.story.step==game.story.LESSON_COUNT,"final node action completes the guide while the real shop is open")
	check(game.coins==lesson_wallet and game.purchased.is_empty(),"tutorial adds no free currency or automatic upgrades")
	check(game.ui.mission_group.visible and game.world.markers[2].visible and game.story.target().is_empty(),"tutorial completion hands over to the first restoration goal")
	game.ui.close_modal();game.story._process(.01)
	var radio_clock=game.story.radio_time
	game.ui.show_help("radio");game.story._process(4)
	check(game.story.radio_time==radio_clock and game.ui.modal.visible,"radio messages pause while reading the journal")
	game.ui.show_help("guide");game.ui.close_modal()
	check(game.story.restart_tutorial(),"field guide can be replayed without resetting the campaign")
	for i in range(3):game.story.on_look(.3)
	game.story._process(1.1)
	Input.action_press("forward");game._move(.15);Input.action_release("forward")
	var halfway=game.progress_data();var half_walk=game.story.walked
	game.story.skip_tutorial();game.apply_progress(halfway);game.ui.update_hud()
	check(game.story.step==1 and is_equal_approx(game.story.walked,half_walk) and game.story.intro_seen,"save round trip restores the exact unfinished lesson")
	game.story.begin_session()
	check(not game.ui.modal.visible,"continuing an unfinished lesson never repeats its opening story")
	var skip_key=InputEventKey.new();skip_key.keycode=KEY_T;skip_key.physical_keycode=KEY_T;skip_key.pressed=true
	game._input(skip_key)
	check(game.story.tutorial_active() and game.story.step==1,"T cannot accidentally dismiss action-based practice")
	game.story.skip_tutorial()
	check(not game.story.tutorial_active() and game.ui.mission_group.visible,"the deliberate journal skip still supports experienced players")
	var legacy_onboarding=halfway.duplicate(true);legacy_onboarding.erase("onboarding")
	legacy_onboarding.repaired=[true,false,true];legacy_onboarding.coins=873
	game.apply_progress(legacy_onboarding);game.ui.update_hud()
	check(not game.story.tutorial_active() and game.story.intro_seen and game.coins==873 and game.progress_data().health==legacy_onboarding.health,"older saves continue directly with original snow and currency")
	check(game.story.seen.has("power") and game.story.seen.has("entrance") and game.story.queue.is_empty(),"older restored facilities populate the journal without replaying messages")
	var old_finished=halfway.duplicate(true);old_finished.onboarding={"version":1,"intro_seen":true,"step":5}
	game.apply_progress(old_finished)
	check(game.story.step==game.story.LESSON_COUNT and not game.story.tutorial_active(),"completed version-one tutorials remain complete after adding a sixth task")
	game.story.restart_tutorial();game.story.step=2;game.bag=game.capacity();game.stats.remote_full=1
	game.player.position=Vector3(22,0,15);game._melt(1)
	check(game.bag==game.capacity() and game.story.collected==0 and not game.story.target().is_empty(),"advanced replay with a full bag offers the physical melter and cannot auto-pass from automation")
	game.player.position=Vector3(11,0,-.4);game.interact();game._melt(.5)
	check(game.bag<game.capacity() and game.story.step==2 and game.story.collected==0,"full bags can be emptied during collection practice without inventing collection progress")
	var damaged=halfway.duplicate(true)
	damaged.onboarding={"version":1,"intro_seen":true,"step":999,"looked":[],"walked":-10,"seen":["unknown","power","power"]}
	game.apply_progress(damaged)
	check(game.story.step==game.story.LESSON_COUNT and game.story.looked==0 and game.story.walked==0 and not game.story.seen.has("unknown") and game.story.seen.count("power")==1,"malformed onboarding fields are bounded and invalid journal IDs are ignored")
	game.new_game();game.story.skip_tutorial();game.coins=1000000
	for zone in range(3):
		for lesson_tile in game.world.snow:
			if lesson_tile.zone==zone:lesson_tile.h=0;game.world.update_tile(lesson_tile)
		game.repair(zone)
	check(game.story.seen.has("power") and game.story.seen.has("switch") and game.story.seen.has("entrance"),"actual facility restorations each unlock their story chapter")
	var seen_count=game.story.seen.size();game.repair(0)
	check(game.story.seen.size()==seen_count,"completed restoration cannot duplicate a story chapter")
	for lesson_tile in game.world.snow:lesson_tile.h=0;game.world.update_tile(lesson_tile)
	game.story.check_ready();game.story.check_ready()
	check(game.story.seen.count("ready")==1,"departure-ready story unlocks once after the full objective")
	game.depart();game._process(10.1)
	check(game.departed and game.story.seen.has("departure") and game.ui.modal.visible,"real departure reaches the new story ending and journal chapter")
	check(not game.story.restart_tutorial(),"completed snow field cannot enter an impossible collection tutorial")
	game.ui.close_modal();game.new_game()
	check(game.story.seen==["arrival"] and not game.story.intro_seen and game.story.step==0 and game.story.queue.is_empty(),"new game clears tutorial and story history without retaining old messages")
	game.story.skip_tutorial();game.player.position=game.NPC_POSITION+Vector3(0,0,2)
	game.coins=119.99;game.ui.sync_currency();game.ui.update_hud()
	check(game.ui.coins_label.text=="119" and not game.buy_tool(),"wallet never rounds up to an unaffordable upgrade price")
	game.new_game()
	game.audio.shutdown()
	await create_timer(0.1).timeout
	game.queue_free()
	await process_frame
	print("RESULT: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
