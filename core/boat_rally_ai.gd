class_name BoatRallyAI
extends RefCounted
## Bot-Steuerung für Boat Rally.

const BoatRallySim = preload("res://core/boat_rally_sim.gd")

var player_id: int
var _next_paddle_s: float = 0.0
var _paddle_interval: float = 0.28
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 173 + 19)
	_paddle_interval = 0.24 + float(p_id % 3) * 0.045

func update(sim: BoatRallySim) -> void:
	var b: BoatRallySim.Boat = sim.boats.get(player_id)
	if b == null or b.finished:
		return

	var steer := 0.0
	var nearest_dz := 9.0
	var danger_x := 0.0
	var has_danger := false
	for m in sim.mines:
		var dz := m.z - b.progress
		if dz > -0.3 and dz < nearest_dz and absf(m.x - b.x) < 1.65:
			nearest_dz = dz
			danger_x = m.x
			has_danger = true

	if has_danger:
		if b.x >= danger_x:
			steer = 1.0 if b.x + 1.4 < BoatRallySim.RIVER_HALF_W else -1.0
		else:
			steer = -1.0 if b.x - 1.4 > -BoatRallySim.RIVER_HALF_W else 1.0
	else:
		steer = clampf(-b.x * 0.15, -0.4, 0.4)

	var paddle := false
	if b.stun_timer <= 0.0 and sim.time_elapsed_s >= _next_paddle_s:
		paddle = true
		_next_paddle_s = sim.time_elapsed_s + _paddle_interval + _rng.randf_range(0.0, 0.08)

	sim.set_player_input(player_id, Vector2(steer, -0.5), paddle, paddle, false)
