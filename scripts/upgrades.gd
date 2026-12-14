extends RefCounted

const BRANCHES = [
	{"name":"제설 장비","color":"e9a947","mark":"01"},
	{"name":"작업 기술","color":"e47e57","mark":"02"},
	{"name":"운반 장비","color":"8db76a","mark":"03"},
	{"name":"이동 능력","color":"69b4ce","mark":"04"},
	{"name":"융설 효율","color":"caa76c","mark":"05"},
	{"name":"자동화","color":"a396d2","mark":"06"}
]

const Balance = preload("res://scripts/balance.gd")
static var NODES = Balance.PROFILE.nodes

# Free graph positions. Four branches split and merge; equipment chains also join other branches.
static var GRAPH_POSITIONS = build_positions()

static func build_positions() -> Dictionary:
	var positions = {
	"tool_1":Vector2(96,90),"tool_2":Vector2(60,210),"tool_3":Vector2(130,330),"tool_4":Vector2(96,450),
	"work_1":Vector2(312,90),"work_2":Vector2(259,248),"work_3":Vector2(365,248),"work_4":Vector2(312,430),
	"bag_1":Vector2(528,90),"bag_2":Vector2(564,210),"bag_3":Vector2(492,330),"bag_4":Vector2(528,450),
	"move_1":Vector2(744,90),"move_2":Vector2(691,248),"move_3":Vector2(797,248),"move_4":Vector2(744,430),
	"eco_1":Vector2(960,90),"eco_2":Vector2(907,248),"eco_3":Vector2(1013,248),"eco_4":Vector2(960,430),
	"auto_1":Vector2(1176,90),"auto_2":Vector2(1123,248),"auto_3":Vector2(1229,248),"auto_4":Vector2(1176,430)
	}
	for branch in range(6):
		var key=["tool","work","bag","move","eco","auto"][branch]
		var x=96+branch*216
		positions[key+"_5"]=Vector2(x-53,620)
		positions[key+"_6"]=Vector2(x+53,620)
		positions[key+"_7"]=Vector2(x,800)
		positions[key+"_8"]=Vector2(x,960)
	return positions

static func find(id: String) -> Dictionary:
	for node in NODES:
		if node.id==id:return node
	return {}
