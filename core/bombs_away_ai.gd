class_name BombsAwayAI
extends RefCounted
## Bot-Steuerung für Bombs Away.

const BombsAwaySim = preload("res://core/bombs_away_sim.gd")

var player_id: int

func _init(p_id: int) -> void:
	player_id = p_id

func update(sim: BombsAwaySim) -> void:
	var p: BombsAwaySim.Islander = sim.islanders.get(player_id)
	if p == null or not p.alive:
		return

	var move := Vector2.ZERO
	# 1. Evade nearby incoming bombs
	for b in sim.bombs:
		var d := p.pos.distance_to(b.target)
		if d < b.radius + 0.9:
			var away := (p.pos - b.target).normalized() if d > 0.05 else -p.pos.normalized()
			move += away * 1.4

	# 2. Counter island tilt & stay away from water edge
	move -= sim.tilt * 1.8
	if p.pos.length() > BombsAwaySim.ISLAND_RADIUS * 0.65:
		move += -p.pos.normalized() * 1.3

	if move.length_squared() < 0.02:
		move = -p.pos * 0.25

	sim.set_player_input(player_id, move.limit_length(1.0), false, false, false)
