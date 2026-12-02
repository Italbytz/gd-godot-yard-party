class_name HurdleAI
extends RefCounted
## Bot-Steuerung für Hurdle.

const HurdleSim = preload("res://core/hurdle_sim.gd")

var player_id: int
var _reaction_bias: float

func _init(p_id: int) -> void:
	player_id = p_id
	_reaction_bias = 0.08 * float(p_id % 3)

func update(sim: HurdleSim) -> void:
	var r: HurdleSim.Runner = sim.runners.get(player_id)
	if r == null or not r.alive:
		return

	var move := Vector2(0.0, -0.35 if r.pos.y > 1.0 else 0.0)
	var jump := false

	for h in sim.hurdles:
		var dz := r.pos.y - h.z
		if dz > 0.2 and dz < (2.6 + _reaction_bias * 4.0) and absf(r.pos.x - h.x_center) <= h.half_w + 0.45:
			jump = true
			break

	sim.set_player_input(player_id, move, jump, jump, false)
