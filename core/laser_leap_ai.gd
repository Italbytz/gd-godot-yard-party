class_name LaserLeapAI
extends RefCounted
## Bot-Steuerung für Laser Leap.

const LaserLeapSim = preload("res://core/laser_leap_sim.gd")

var player_id: int
var _lead_angle: float
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 97 + 13)
	_lead_angle = 0.34 + 0.06 * float(p_id % 3)

func update(sim: LaserLeapSim) -> void:
	var j: LaserLeapSim.Jumper = sim.jumpers.get(player_id)
	if j == null or not j.alive:
		return
	var p_angle := fposmod(atan2(j.pos.y, j.pos.x), TAU)
	var diff := fposmod(p_angle - sim.beam_angle, TAU) if sim.beam_dir >= 0.0 else fposmod(sim.beam_angle - p_angle, TAU)
	var jitter := 1.0 if sim.beam_speed < 3.6 else _rng.randf_range(0.78, 1.18)
	var jump := (diff > 0.05 and diff < _lead_angle * (sim.beam_speed / 2.2) * jitter)
	sim.set_player_input(player_id, Vector2.ZERO, jump, jump, false)
