class_name SignalFlagAI
extends RefCounted
## Bot-Steuerung für Signal Flag.

const SignalFlagSim = preload("res://core/signal_flag_sim.gd")

var player_id: int
var _reaction_delay: float = 0.0
var _last_round: int = -1
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 173 + 29)

func update(sim: SignalFlagSim) -> void:
	var r: SignalFlagSim.Reactor = sim.reactors.get(player_id)
	if r == null or not r.alive or sim.phase != SignalFlagSim.Phase.ACTIVE:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	if sim.round_idx != _last_round:
		_last_round = sim.round_idx
		_reaction_delay = _rng.randf_range(0.35, 0.95)

	if sim.is_bluff:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	var elapsed := 2.2 - sim.phase_timer_s
	if elapsed >= _reaction_delay and not r.reacted_this_round:
		var mv := Vector2.ZERO
		var act := false
		match sim.current_cmd:
			SignalFlagSim.Cmd.LEFT: mv = Vector2(-1.0, 0.0)
			SignalFlagSim.Cmd.RIGHT: mv = Vector2(1.0, 0.0)
			SignalFlagSim.Cmd.ACTION: act = true
		sim.set_player_input(player_id, mv, act, act, false)
	else:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
