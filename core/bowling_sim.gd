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
const GRAVITY := 24.0
const JUMP_VEL := 8.8

class Participant:
	var id: int
	var is_bowler: bool
	var pos: Vector2 = Vector2.ZERO
	var y: float = 0.0
	var vel_y: float = 0.0
	var alive: bool = true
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
var _next_ball_id: int = 1

func _init(player_count: int = 4) -> void:
	time_limit_s = 35.0
	setup_players(player_count)

func setup_players(count: int) -> void:
	participants.clear()
	balls.clear()
	bowler_cooldown = 0.25
	participants[1] = Participant.new(1, true, Vector2(0.0, BOWLER_Z))
	for i in range(1, count):
		var x := -2.6 + float(i - 1) * 2.6
		participants[i + 1] = Participant.new(i + 1, false, Vector2(x, -2.0))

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
	if p == null:
		return 0
	if p.is_bowler:
		var knocked := 0
		for id in participants:
			if id != 1 and not participants[id].alive:
				knocked += 1
		return knocked * 50
	return 100 if p.alive else 0

func get_stat_key() -> String:
	return "bowling"

func get_announcement_text() -> String:
	if time_elapsed_s < 0.2:
		return "1 vs 3 — AUSWEICHEN!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	bowler_cooldown = maxf(0.0, bowler_cooldown - dt)

	# 1. Bowler (Player 1)
	var bowler: Participant = participants.get(1)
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
				runner_eliminated.emit(id)
				break
		if p.alive:
			alive_runners += 1

	if alive_runners == 0 or time_elapsed_s >= time_limit_s:
		_finish_round(alive_runners == 0)

func _finish_round(bowler_won: bool) -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	for id in participants:
		var p: Participant = participants[id]
		if p.is_bowler:
			p.placement = 1 if bowler_won else 2
		else:
			p.placement = 2 if bowler_won else (1 if p.alive else 3)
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
