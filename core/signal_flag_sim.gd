class_name SignalFlagSim
extends MinigameBase
## Clean-Room Simulation für Signal Flag (Shy Guy Says / Mario Party).
## 4 Spieler reagieren auf echte Signal-Kommandos und dürfen bei Bluffs ("NICHT!") nicht drücken!

signal signal_shown(round_idx: int, cmd_id: int, is_bluff: bool)
signal player_eliminated(id: int)
signal round_ended(winner_ids: Array[int])

enum Cmd { LEFT, RIGHT, ACTION }
enum Phase { WAIT, ACTIVE }

const MAX_ROUNDS := 10
const CMD_NAMES := ["LINKS ◀", "RECHTS ▶", "AKTION ★"]

class Reactor:
	var id: int
	var lives: int = 3
	var score: int = 0
	var alive: bool = true
	var reacted_this_round: bool = false
	var last_dir: Vector2 = Vector2.ZERO
	var placement: int = 0

	func _init(p_id: int) -> void:
		id = p_id

var reactors: Dictionary = {}
var phase: Phase = Phase.WAIT
var phase_timer_s: float = 0.75
var round_idx: int = 0
var current_cmd: int = -1
var is_bluff: bool = false
var _solve_count: int = 0
var _eliminated_order: Array[int] = []
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 45.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	reactors.clear()
	_eliminated_order.clear()
	round_idx = 0
	current_cmd = -1
	is_bluff = false
	phase = Phase.WAIT
	phase_timer_s = 0.75
	for i in range(count):
		reactors[i + 1] = Reactor.new(i + 1)

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	if state != State.RUNNING:
		return
	var r: Reactor = reactors.get(player_id)
	if r == null or not r.alive:
		return

	var pressed := -1
	if action_a_just:
		pressed = Cmd.ACTION
	elif move.x < -0.55 and r.last_dir.x >= -0.55:
		pressed = Cmd.LEFT
	elif move.x > 0.55 and r.last_dir.x <= 0.55:
		pressed = Cmd.RIGHT
	r.last_dir = move

	if pressed < 0 or phase != Phase.ACTIVE or r.reacted_this_round:
		return

	r.reacted_this_round = true
	if is_bluff:
		_penalize(r)
	elif pressed == current_cmd:
		_solve_count += 1
		r.score += maxi(1, 4 - _solve_count)
	else:
		_penalize(r)

func _penalize(r: Reactor) -> void:
	r.lives -= 1
	if r.lives <= 0:
		r.alive = false
		_eliminated_order.append(r.id)
		player_eliminated.emit(r.id)

func get_player_alive(player_id: int) -> bool:
	var r: Reactor = reactors.get(player_id)
	return r != null and r.alive

func get_player_score(player_id: int) -> int:
	var r: Reactor = reactors.get(player_id)
	return r.score if r != null else 0

func get_player_meter(player_id: int) -> float:
	var r: Reactor = reactors.get(player_id)
	return float(r.lives) / 3.0 if r != null else 0.0

func get_announcement_text() -> String:
	if phase != Phase.ACTIVE or current_cmd < 0:
		return ""
	if is_bluff:
		return "NICHT DRÜCKEN! (%s)" % CMD_NAMES[current_cmd]
	return "JETZT: %s" % CMD_NAMES[current_cmd]

func get_stat_key() -> String:
	return "signal_flag"

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	if time_elapsed_s >= time_limit_s:
		_finish_round()
		return

	var alive_count := 0
	for id in reactors:
		if reactors[id].alive:
			alive_count += 1
	if alive_count <= 1:
		_finish_round()
		return

	phase_timer_s -= dt
	if phase == Phase.WAIT:
		if phase_timer_s <= 0.0:
			if round_idx >= MAX_ROUNDS:
				_finish_round()
				return
			round_idx += 1
			current_cmd = _rng.randi_range(0, 2)
			is_bluff = (_rng.randf() < 0.28)
			phase = Phase.ACTIVE
			phase_timer_s = 1.9 if is_bluff else 2.2
			_solve_count = 0
			for id in reactors:
				reactors[id].reacted_this_round = false
			signal_shown.emit(round_idx, current_cmd, is_bluff)
	else:
		if phase_timer_s <= 0.0 or (not is_bluff and _solve_count >= alive_count):
			if not is_bluff:
				for id in reactors:
					var r: Reactor = reactors[id]
					if r.alive and not r.reacted_this_round:
						_penalize(r)
			else:
				for id in reactors:
					var r: Reactor = reactors[id]
					if r.alive and not r.reacted_this_round:
						r.score += 1
			phase = Phase.WAIT
			phase_timer_s = 0.65
			current_cmd = -1
			if round_idx >= MAX_ROUNDS:
				_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var alive_ids: Array[int] = []
	for id in reactors:
		if reactors[id].alive:
			alive_ids.append(id)
	alive_ids.sort_custom(func(a, b): return reactors[a].score > reactors[b].score)
	var place := 1
	for i in range(alive_ids.size()):
		if i > 0 and reactors[alive_ids[i]].score < reactors[alive_ids[i - 1]].score:
			place = i + 1
		reactors[alive_ids[i]].placement = place
	var elim_place := reactors.size()
	for id in _eliminated_order:
		reactors[id].placement = elim_place
		elim_place -= 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in reactors:
		if reactors[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in reactors:
		s[id] = reactors[id].score
	return s
