class_name HauntedDreamsAI
extends RefCounted
## Bot-Steuerung für Haunted Dreams mit individuellen Sektor-Präferenzen und Reaktionszeit.

const HauntedDreamsSim = preload("res://core/haunted_dreams_sim.gd")

var player_id: int
var _home_dir: Vector2 = Vector2.RIGHT
var _speed_scale: float = 0.85
var _target_id: int = -1
var _pause_until_s: float = 0.0
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 211 + 31)
	var a := (TAU / 4.0) * float(p_id - 1) + PI * 0.25
	_home_dir = Vector2(cos(a), sin(a))
	_speed_scale = 0.80 + float(p_id % 3) * 0.045

func update(sim: HauntedDreamsSim) -> void:
	var g: HauntedDreamsSim.Guardian = sim.guardians.get(player_id)
	if g == null:
		return

	if sim.time_elapsed_s < _pause_until_s:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	var best_ghost: HauntedDreamsSim.GhostEntity = null
	var best_score := -1.0
	var best_dist := 999.0
	for gh in sim.ghosts:
		var d_me := g.pos.distance_to(gh.pos)
		var d_core := gh.pos.length()
		var sector_align := 1.0 + maxf(0.0, _home_dir.dot(gh.pos.normalized())) * 0.45
		var priority := (float(gh.value) * sector_align) / maxf(1.0, d_me * 0.7 + d_core * 0.3)
		if priority > best_score:
			best_score = priority
			best_ghost = gh
			best_dist = d_me

	if best_ghost != null and best_ghost.id != _target_id:
		if _target_id != -1:
			_pause_until_s = sim.time_elapsed_s + _rng.randf_range(0.28, 0.55)
		_target_id = best_ghost.id
		if sim.time_elapsed_s < _pause_until_s:
			sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
			return

	var move := Vector2.ZERO
	if best_ghost != null and best_dist > 0.1:
		move = (best_ghost.pos - g.pos).normalized() * _speed_scale
	var pulse := (best_ghost != null and best_dist < 1.65 and g.pulse_cd <= 0.0)
	sim.set_player_input(player_id, move, pulse, pulse, false)
