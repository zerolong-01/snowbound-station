extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world=load("res://scripts/world.gd").new()
	root.add_child(world)
	world.build()
	world.set_process(false)
	var balance=load("res://scripts/balance.gd")
	var builds=[[],["tool_1","work_1","bag_1"],["tool_1","tool_2","tool_3","work_1","work_2","work_3","work_4"]]
	var all=[]
	for node in balance.PROFILE.nodes:all.append(node.id)
	builds.append(all)
	var checks=[]
	for build in builds:checks.append({"owned":build,"stats":balance.stats(build)})
	var destination="res://tests/balance-layout.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--layout-output="):destination=arg.trim_prefix("--layout-output=")
	var file=FileAccess.open(destination,FileAccess.WRITE)
	if file==null:quit(1);return
	file.store_string(JSON.stringify({"tiles":world.snow,"mass":world.total_mass,"statsChecks":checks}))
	file.close()
	print("EXPORTED ",world.snow.size()," snow tiles; work units=",world.total_mass)
	world.queue_free()
	await process_frame
	quit()
