class_name HarvestFoodAI
extends RefCounted
## Bot-Steuerung für Harvest Food.

const HarvestFoodSim = preload("res://core/harvest_food_sim.gd")

var player_id: int

func _init(p_id: int) -> void:
	player_id = p_id

func update(sim: HarvestFoodSim) -> void:
	var h: HarvestFoodSim.Harvester = sim.harvesters.get(player_id)
	if h == null:
		return

	var target := Vector2.ZERO
	if h.carrying_value > 0:
		target = HarvestFoodSim.GOAL_POSITIONS[(player_id - 1) % HarvestFoodSim.GOAL_POSITIONS.size()]
	else:
		var best_score := -1e9
		for it in sim.items:
			var d := h.pos.distance_to(it.pos)
			var score := float(it.value) * 3.0 - d
			if score > best_score:
				best_score = score
				target = it.pos
	var move := (target - h.pos).normalized() if h.pos.distance_to(target) > 0.1 else Vector2.ZERO
	sim.set_player_input(player_id, move, false, false, false)
