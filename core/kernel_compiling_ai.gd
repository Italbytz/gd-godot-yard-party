class_name KernelCompilingAI
extends RefCounted
## Bot-Steuerung für Kernel Compiling.

const KernelCompilingSim = preload("res://core/kernel_compiling_sim.gd")

var player_id: int
var _reaction_delay: float = 0.0
var _last_round: int = -1
var _rng := RandomNumberGenerator.new()

func _init(p_id: int) -> void:
	player_id = p_id
	_rng.seed = hash(p_id * 97 + 13)

func update(sim: KernelCompilingSim) -> void:
	var c: KernelCompilingSim.Coder = sim.coders.get(player_id)
	if c == null or sim.phase != KernelCompilingSim.Phase.ACTIVE:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
		return

	if sim.round_idx != _last_round:
		_last_round = sim.round_idx
		_reaction_delay = _rng.randf_range(0.32, 0.95)

	var elapsed := 2.6 - sim.phase_timer_s
	if elapsed >= _reaction_delay and not c.solved_this_round:
		var mv := Vector2.ZERO
		var act := false
		match sim.current_prompt:
			KernelCompilingSim.Prompt.UP: mv = Vector2(0.0, -1.0)
			KernelCompilingSim.Prompt.DOWN: mv = Vector2(0.0, 1.0)
			KernelCompilingSim.Prompt.LEFT: mv = Vector2(-1.0, 0.0)
			KernelCompilingSim.Prompt.RIGHT: mv = Vector2(1.0, 0.0)
			KernelCompilingSim.Prompt.ACTION: act = true
		sim.set_player_input(player_id, mv, act, act, false)
	else:
		sim.set_player_input(player_id, Vector2.ZERO, false, false, false)
