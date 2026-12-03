class_name HauntedDreamsAI
extends RefCounted
## Bot-Steuerung für Haunted Dreams.

const HauntedDreamsSim = preload("res://core/haunted_dreams_sim.gd")

var player_id: int

func _init(p_id: int) -> void:
	player_id = p_id

func update(sim: HauntedDreamsSim) -> void:
	var g: HauntedDreamsSim.Guardian = sim.guardians.get(player_id)
	if g == null:
		return

	var best_target := Vector2.ZERO
	var best_score := -1.0
	var best_dist := 999.0
	for gh in sim.ghosts:
		var d_me := g.pos.distance_to(gh.pos)
		var d_core := gh.pos.length()
		var priority := float(gh.value) / maxf(0.8, d_me * 0.6 + d_core * 0.4)
		if priority > best_score:
			best_score = priority
			best_target = gh.pos
			best_dist = d_me

	var move := Vector2.ZERO
	if best_score > 0.0 and best_dist > 0.1:
		move = (best_target - g.pos).normalized()
	var pulse := (best_score > 0.0 and best_dist < 1.75 and g.pulse_cd <= 0.0)
	sim.set_player_input(player_id, move, pulse, pulse, false)
