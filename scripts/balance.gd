extends RefCounted

# One profile feeds runtime, tests and the campaign simulator.
static var PROFILE: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/campaign.json"))

static func stats(purchased: Array) -> Dictionary:
	var result: Dictionary = PROFILE.base_stats.duplicate()
	# Tier replacements first, then additive bonuses, then compounding multipliers.
	# Purchase order must never affect the result.
	for operation in ["max","add","mul"]:
		for node in PROFILE.nodes:
			if not purchased.has(node.id):continue
			var values: Dictionary = node.effects.get(operation,{})
			for key in values:
				match operation:
					"max":result[key]=maxf(result[key],values[key])
					"add":result[key]+=values[key]
					"mul":result[key]*=values[key]
	result.move*=result.move_bonus
	result.sprint*=result.move_bonus
	return result

static func density(x: float, z: float) -> float:
	var train_drift=exp(-pow((x+6.0)/17.0,4)-pow((z-8.0)/5.8,4))
	var entrance_drift=exp(-pow((x+8.0)/10.0,2)-pow((z+3.2)/3.6,2))
	var outer=PROFILE.outer_density_multiplier if x < -25.21 or x > 25.21 or z < -17.41 or z > 16.21 else 1.0
	return PROFILE.density_scale*(0.35+0.65*train_drift+0.45*entrance_drift)*outer
