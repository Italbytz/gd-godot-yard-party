class_name BumperAI
extends RefCounted
## Heuristik-KI für Bumper Balls.
## Hält Sicherheitsabstand zum Rand und rammt Gegner in Richtung Abgrund.

var player_id: int


func _init(p_id: int) -> void:
	player_id = p_id


func update(sim: BumperBallsSim) -> void:
	var me: BumperBallsSim.Ball = sim.balls.get(player_id)
	if me == null or not me.alive:
		return

	# 1. Selbsterhaltung: Wenn zu nah am Rand, mit voller Kraft zum Zentrum steuern
	var dist_from_center := me.pos.length()
	if dist_from_center > BumperBallsSim.ARENA_RADIUS * 0.62:
		var back_to_center := -me.pos.normalized()
		sim.set_input(player_id, back_to_center)
		return

	# 2. Zielsuche (SuperTuxParty-inspiriert): Gegner priorisieren, die nahe am Rand stehen
	var target_enemy: BumperBallsSim.Ball = null
	var best_score := -INF

	for id in sim.balls:
		if id == player_id:
			continue
		var enemy: BumperBallsSim.Ball = sim.balls[id]
		if not enemy.alive:
			continue
		var edge_threat := enemy.pos.length()
		var dist := me.pos.distance_to(enemy.pos)
		var score := edge_threat * 1.4 - dist * 0.35
		if score > best_score:
			best_score = score
			target_enemy = enemy

	if target_enemy == null:
		sim.set_input(player_id, Vector2.ZERO)
		return

	# 3. Rammen: leicht von innen nach außen stoßen, um Gegner über den Rand zu befördern
	var outward := target_enemy.pos.normalized() if target_enemy.pos.length_squared() > 0.01 else Vector2.ZERO
	var aim_point := target_enemy.pos + outward * 0.35
	var attack_dir := (aim_point - me.pos).normalized()
	sim.set_input(player_id, attack_dir)
