class_name BowlingAI
extends RefCounted
## Bot-Steuerung für Bowling 1v3 (Bowler + Runner).

const BowlingSim = preload("res://core/bowling_sim.gd")

var player_id: int

func _init(p_id: int) -> void:
	player_id = p_id

func update(sim: BowlingSim) -> void:
	var p: BowlingSim.Participant = sim.participants.get(player_id)
	if p == null or not p.alive:
		return

	if p.is_bowler:
		var target_x := 0.0
		var best_dist := 1e9
		for id in sim.participants:
			var r: BowlingSim.Participant = sim.participants[id]
			if not r.is_bowler and r.alive:
				var d := absf(r.pos.x - p.pos.x)
				if d < best_dist:
					best_dist = d
					target_x = r.pos.x
		var dx := clampf(target_x - p.pos.x, -1.0, 1.0)
		var shoot := (absf(target_x - p.pos.x) < 0.7 and sim.bowler_cooldown <= 0.0)
		sim.set_player_input(player_id, Vector2(dx, 0.0), shoot, shoot, false)
	else:
		var move := Vector2.ZERO
		var jump := false
		for b in sim.balls:
			var dz := b.pos.y - p.pos.y
			if dz > -0.5 and dz < 5.5 and absf(b.pos.x - p.pos.x) < b.radius + 1.0:
				var away_x := 1.0 if p.pos.x >= b.pos.x else -1.0
				if absf(p.pos.x + away_x * 1.5) > BowlingSim.LANE_HALF_W - 0.5:
					away_x = -away_x
				move.x = away_x
				if dz > 0.2 and dz < 2.2:
					jump = true
				break
		sim.set_player_input(player_id, move, jump, jump, false)
