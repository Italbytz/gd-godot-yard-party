class_name BowlingSim
extends MinigameBase
## Clean-Room Simulation für Bowling 1v3 (SuperTuxParty-inspiriert).
## Spieler 1 rollt Neon-Energiekugeln auf die Bahn; Spieler 2-4 weichen aus oder springen.

signal ball_launched(x: float)
signal runner_eliminated(id: int)
signal round_ended(winner_ids: Array[int])

const LANE_HALF_W := 4.8
const RUNNER_MIN_Z := -5.5
const RUNNER_MAX_Z := 1.5
const BOWLER_Z := 6.8
const BALL_SPEED := 15.5
const BALL_RADIUS := 0.85
const SHOT_COOLDOWN := 0.95
const TURN_DURATION := 9.0
const GRAVITY := 24.0
const JUMP_VEL := 8.8

class Participant:
	var id: int
	var is_bowler: bool
	var pos: Vector2 = Vector2.ZERO
	var y: float = 0.0
	var vel_y: float = 0.0
	var alive: bool = true
	var score: int = 0
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO
	var action_queued: bool = false

	func _init(p_id: int, p_bowler: bool, p_pos: Vector2) -> void:
		id = p_id
		is_bowler = p_bowler
		pos = p_pos

class BowlingBall:
	var id: int
	var pos: Vector2 # x, z
	var radius: float = BALL_RADIUS

	func _init(p_id: int, p_x: float, p_z: float) -> void:
		id = p_id
		pos = Vector2(p_x, p_z)

var participants: Dictionary = {}
var balls: Array[BowlingBall] = []
var bowler_cooldown: float = 0.0
var current_bowler_id: int = 1
var turn_index: int = 0
var turn_elapsed: float = 0.0
var total_turns: int = 4
var _next_ball_id: int = 1

func _init(player_count: int = 4) -> void:
	setup_players(player_count)

func setup_players(count: int) -> void:
	participants.clear()
	balls.clear()
	total_turns = maxi(1, count)
	time_limit_s = float(total_turns) * TURN_DURATION
	for i in range(count):
		participants[i + 1] = Participant.new(i + 1, i == 0, Vector2.ZERO)
	_start_turn(0)

func _start_turn(t_idx: int) -> void:
	turn_index = t_idx
	turn_elapsed = 0.0
	current_bowler_id = t_idx + 1
	bowler_cooldown = 0.25
	balls.clear()
	var runner_slot := 0
	for id in participants:
		var p: Participant = participants[id]
		p.y = 0.0
		p.vel_y = 0.0
		p.alive = true
		p.action_queued = false
		p.is_bowler = (id == current_bowler_id)
		if p.is_bowler:
			p.pos = Vector2(0.0, BOWLER_Z)
		else:
			var x := -2.6 + float(runner_slot) * 2.6
			p.pos = Vector2(x, -2.0)
			runner_slot += 1

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var p: Participant = participants.get(player_id)
	if p != null and p.alive:
		p.input_dir = move.limit_length(1.0)
		if action_a_just:
			p.action_queued = true

func get_player_alive(player_id: int) -> bool:
	var p: Participant = participants.get(player_id)
	return p != null and p.alive

func get_player_score(player_id: int) -> int:
	var p: Participant = participants.get(player_id)
	return p.score if p != null else 0

func get_stat_key() -> String:
	return "bowling"

func get_announcement_text() -> String:
	if turn_elapsed < 1.35:
		return "P%d BOWLT!" % current_bowler_id
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	turn_elapsed += dt
	bowler_cooldown = maxf(0.0, bowler_cooldown - dt)

	# 1. Active Bowler
	var bowler: Participant = participants.get(current_bowler_id)
	if bowler:
		bowler.pos.x = clampf(bowler.pos.x + bowler.input_dir.x * 7.2 * dt, -LANE_HALF_W + 0.8, LANE_HALF_W - 0.8)
		if bowler.action_queued and bowler_cooldown <= 0.0:
			bowler_cooldown = SHOT_COOLDOWN
			balls.append(BowlingBall.new(_next_ball_id, bowler.pos.x, BOWLER_Z - 1.0))
			_next_ball_id += 1
			ball_launched.emit(bowler.pos.x)
		bowler.action_queued = false

	# 2. Move balls toward -Z
	for i in range(balls.size() - 1, -1, -1):
		var b := balls[i]
		b.pos.y -= BALL_SPEED * dt
		if b.pos.y < RUNNER_MIN_Z - 3.0:
			balls.remove_at(i)

	# 3. Runners (Players 2..4)
	var alive_runners := 0
	for id in participants:
		var p: Participant = participants[id]
		if p.is_bowler or not p.alive:
			continue
		if p.action_queued and p.y <= 0.02:
			p.vel_y = JUMP_VEL
		p.action_queued = false

		p.y += p.vel_y * dt
		if p.y > 0.0 or p.vel_y > 0.0:
			p.vel_y -= GRAVITY * dt
		if p.y <= 0.0:
			p.y = 0.0
			p.vel_y = 0.0

		p.pos.x = clampf(p.pos.x + p.input_dir.x * 6.4 * dt, -LANE_HALF_W + 0.45, LANE_HALF_W - 0.45)
		p.pos.y = clampf(p.pos.y + p.input_dir.y * 6.4 * dt, RUNNER_MIN_Z, RUNNER_MAX_Z)

		for b in balls:
			if p.pos.distance_to(b.pos) < b.radius + 0.42 and p.y < b.radius * 1.25:
				p.alive = false
				if bowler:
					bowler.score += 35
				runner_eliminated.emit(id)
				break
		if p.alive:
			alive_runners += 1

	if alive_runners == 0 or turn_elapsed >= TURN_DURATION:
		for id in participants:
			var rp: Participant = participants[id]
			if not rp.is_bowler and rp.alive:
				rp.score += 25
		if turn_index + 1 < total_turns:
			_start_turn(turn_index + 1)
		else:
			_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var ordered: Array = participants.values()
	ordered.sort_custom(func(a: Participant, b: Participant) -> bool: return a.score > b.score)
	var top_score: int = ordered[0].score if not ordered.is_empty() else 0
	for i in range(ordered.size()):
		var part: Participant = ordered[i]
		part.placement = 1 if part.score == top_score else (i + 1)
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in participants:
		if participants[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in participants:
		s[id] = get_player_score(id)
	return s
