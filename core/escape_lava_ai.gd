class_name EscapeLavaAI
extends RefCounted
## Bot-Steuerung für Escape from Lava.

const EscapeLavaSim = preload("res://core/escape_lava_sim.gd")

var player_id: int
var _target_door: int = 0
var _last_floor: int = -1
var _pause_until_s: float = 0.0
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 131 + 7)

func update(sim: EscapeLavaSim) -> void:
	var c: EscapeLavaSim.Climber = sim.climbers.get(player_id)
	if c == null or not c.alive or c.escaped:
		return

	if c.floor_idx != _last_floor:
		if _last_floor >= 0:
			_pause_until_s = sim.time_elapsed_s + 0.40 + _rng.randf_range(0.0, 0.25)
		_last_floor = c.floor_idx
		_target_door = _rng.randi_range(0, 2)

	if sim.time_elapsed_s < _pause_until_s:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	# Avoid known locked door, prefer known open door
	var cur_key := "%d_%d" % [c.floor_idx, _target_door]
	if sim.revealed_doors.has(cur_key) and not sim.revealed_doors[cur_key]:
		for d_idx in range(3):
			var k := "%d_%d" % [c.floor_idx, d_idx]
			if not sim.revealed_doors.has(k) or sim.revealed_doors[k]:
				_target_door = d_idx
				break
	for d_idx in range(3):
		var k := "%d_%d" % [c.floor_idx, d_idx]
		if sim.revealed_doors.has(k) and sim.revealed_doors[k]:
			_target_door = d_idx
			break

	var target := Vector2(EscapeLavaSim.DOOR_XS[_target_door], EscapeLavaSim.DOOR_Z)
	var delta := (target - c.pos).normalized() * 0.88
	sim.set_player_input(player_id, delta, false, false, false)
