class_name CrazyCutterAI
extends RefCounted
## Bot-Steuerung für Crazy Cutter.

const CrazyCutterSim = preload("res://core/crazy_cutter_sim.gd")

var player_id: int
var _wp_idx: int = 1
var _speed_scale: float = 0.88

func _init(p_id: int) -> void:
	player_id = p_id
	_speed_scale = 0.82 + float(p_id % 3) * 0.04

func update(sim: CrazyCutterSim) -> void:
	var c: CrazyCutterSim.Cutter = sim.cutters.get(player_id)
	if c == null or sim.contour.is_empty():
		return
	if c.covered_count >= CrazyCutterSim.CONTOUR_POINTS:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	var target := sim.contour[_wp_idx % sim.contour.size()]
	if c.pos.distance_to(target) < 0.35:
		_wp_idx = (_wp_idx + 1) % sim.contour.size()
		target = sim.contour[_wp_idx]

	var wobble := Vector2(sin(sim.time_elapsed_s * 3.5 + float(player_id)), cos(sim.time_elapsed_s * 2.9 + float(player_id))) * 0.16
	var dir := (target - c.pos).normalized() + wobble
	sim.set_player_input(player_id, dir.limit_length(1.0) * _speed_scale, false, false, false)
