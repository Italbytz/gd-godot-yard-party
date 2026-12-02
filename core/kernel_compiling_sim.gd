class_name KernelCompilingSim
extends MinigameBase
## Clean-Room Simulation für Kernel Compiling (SuperTuxParty-inspiriert).
## 4 Spieler reagieren per Quick-Time-Event auf angezeigte Richtungs- oder Aktions-Prompts.

signal prompt_shown(round_idx: int, prompt_id: int)
signal player_succeeded(id: int, points: int)
signal player_failed(id: int)
signal round_ended(winner_ids: Array[int])

enum Prompt { UP, DOWN, LEFT, RIGHT, ACTION }
enum Phase { WAIT, ACTIVE }

const MAX_ROUNDS := 10
const PROMPT_NAMES := ["HOCH ▲", "RUNTER ▼", "LINKS ◀", "RECHTS ▶", "AKTION ★"]

class Coder:
	var id: int
	var score: int = 0
	var lockout_s: float = 0.0
	var solved_this_round: bool = false
	var last_dir: Vector2 = Vector2.ZERO
	var placement: int = 0

	func _init(p_id: int) -> void:
		id = p_id

var coders: Dictionary = {}
var phase: Phase = Phase.WAIT
var phase_timer_s: float = 0.7
var round_idx: int = 0
var current_prompt: int = -1
var _round_solve_count: int = 0
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 45.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	coders.clear()
	round_idx = 0
	current_prompt = -1
	phase = Phase.WAIT
	phase_timer_s = 0.7
	for i in range(count):
		coders[i + 1] = Coder.new(i + 1)

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	if state != State.RUNNING:
		return
	var c: Coder = coders.get(player_id)
	if c == null or c.lockout_s > 0.0 or c.solved_this_round:
		if c != null:
			c.last_dir = move
		return

	var pressed_prompt := -1
	if action_a_just:
		pressed_prompt = Prompt.ACTION
	elif move.y < -0.55 and c.last_dir.y >= -0.55:
		pressed_prompt = Prompt.UP
	elif move.y > 0.55 and c.last_dir.y <= 0.55:
		pressed_prompt = Prompt.DOWN
	elif move.x < -0.55 and c.last_dir.x >= -0.55:
		pressed_prompt = Prompt.LEFT
	elif move.x > 0.55 and c.last_dir.x <= 0.55:
		pressed_prompt = Prompt.RIGHT
	c.last_dir = move

	if pressed_prompt < 0 or phase != Phase.ACTIVE:
		return

	if pressed_prompt == current_prompt:
		c.solved_this_round = true
		_round_solve_count += 1
		var pts := maxi(1, 4 - _round_solve_count)
		c.score += pts
		player_succeeded.emit(player_id, pts)
	else:
		c.lockout_s = 0.85
		player_failed.emit(player_id)

func get_player_score(player_id: int) -> int:
	var c: Coder = coders.get(player_id)
	return c.score if c != null else 0

func get_player_meter(player_id: int) -> float:
	var c: Coder = coders.get(player_id)
	if c == null:
		return 0.0
	return 0.25 if c.lockout_s > 0.0 else 1.0

func get_announcement_text() -> String:
	if phase != Phase.ACTIVE or current_prompt < 0:
		return ""
	return "DRÜCKE: %s" % PROMPT_NAMES[current_prompt]

func get_stat_key() -> String:
	return "kernel"

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	if time_elapsed_s >= time_limit_s:
		_finish_round()
		return

	for id in coders:
		var c: Coder = coders[id]
		if c.lockout_s > 0.0:
			c.lockout_s = maxf(0.0, c.lockout_s - dt)

	phase_timer_s -= dt
	if phase == Phase.WAIT:
		if phase_timer_s <= 0.0:
			if round_idx >= MAX_ROUNDS:
				_finish_round()
				return
			round_idx += 1
			current_prompt = _rng.randi_range(0, 4)
			phase = Phase.ACTIVE
			phase_timer_s = 2.6
			_round_solve_count = 0
			for id in coders:
				coders[id].solved_this_round = false
			prompt_shown.emit(round_idx, current_prompt)
	else:
		if phase_timer_s <= 0.0 or _round_solve_count >= coders.size():
			phase = Phase.WAIT
			phase_timer_s = 0.65
			current_prompt = -1
			if round_idx >= MAX_ROUNDS:
				_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var sorted_ids: Array[int] = []
	for id in coders:
		sorted_ids.append(id)
	sorted_ids.sort_custom(func(a, b): return coders[a].score > coders[b].score)
	var place := 1
	for i in range(sorted_ids.size()):
		if i > 0 and coders[sorted_ids[i]].score < coders[sorted_ids[i - 1]].score:
			place = i + 1
		coders[sorted_ids[i]].placement = place
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in coders:
		if coders[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in coders:
		s[id] = coders[id].score
	return s
