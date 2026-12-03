class_name BoatRallySim
extends MinigameBase
## Clean-Room Simulation für Boat Rally (SuperTuxParty-inspiriert).
## 4 Boote paddeln um die Wette ins Ziel und weichen treibenden Neon-Minen aus.

signal boat_paddled(id: int)
signal boat_hit(id: int, mine_id: int)
signal boat_finished(id: int)
signal round_ended(winner_ids: Array[int])

const RIVER_HALF_W := 5.4
const RACE_DISTANCE := 60.0
const CRUISE_SPEED := 3.0
const MAX_SPEED := 11.5
const PADDLE_IMPULSE := 3.2
const WATER_DRAG := 4.2
const STEER_SPEED := 5.8
const MINE_HIT_RADIUS := 0.95
const STUN_DURATION := 1.15
const FINISH_BONUSES: Array[int] = [30, 15, 5, 0]

class Boat:
	var id: int
	var x: float
	var progress: float = 0.0
	var speed: float = CRUISE_SPEED
	var stun_timer: float = 0.0
	var finished: bool = false
	var placement: int = 0
	var steer_input: float = 0.0
	var throttle_input: float = 0.0
	var paddle_queued: bool = false

	func _init(p_id: int, p_x: float) -> void:
		id = p_id
		x = p_x

class Mine:
	var id: int
	var x: float
	var z: float # progress coordinate (0..RACE_DISTANCE)

	func _init(p_id: int, p_x: float, p_z: float) -> void:
		id = p_id
		x = p_x
		z = p_z

var boats: Dictionary = {}
var mines: Array[Mine] = []
var _finish_order: Array[int] = []
var _next_mine_id: int = 1
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 35.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	boats.clear()
	mines.clear()
	_finish_order.clear()
	_next_mine_id = 1
	for i in range(count):
		var start_x := -3.0 + float(i) * 2.0
		boats[i + 1] = Boat.new(i + 1, start_x)
	# Seed mines along the river course (leave first 6m safe)
	var z := 7.0
	while z < RACE_DISTANCE - 3.5:
		var count_row := 1 if _rng.randf() < 0.45 else 2
		for _m in range(count_row):
			var mx := _rng.randf_range(-RIVER_HALF_W + 0.85, RIVER_HALF_W - 0.85)
			mines.append(Mine.new(_next_mine_id, mx, z + _rng.randf_range(-1.1, 1.1)))
			_next_mine_id += 1
		z += _rng.randf_range(3.6, 5.2)

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var b: Boat = boats.get(player_id)
	if b != null and not b.finished:
		b.steer_input = clampf(move.x, -1.0, 1.0)
		b.throttle_input = clampf(-move.y, 0.0, 1.0)
		if action_a_just:
			b.paddle_queued = true

func get_player_alive(player_id: int) -> bool:
	var b: Boat = boats.get(player_id)
	return b != null and b.stun_timer <= 0.0

func get_player_score(player_id: int) -> int:
	var b: Boat = boats.get(player_id)
	if b == null:
		return 0
	if b.finished:
		var idx := _finish_order.find(player_id)
		var bonus: int = FINISH_BONUSES[idx] if (idx >= 0 and idx < FINISH_BONUSES.size()) else 0
		return 100 + bonus
	return clampi(int((b.progress / RACE_DISTANCE) * 100.0), 0, 99)

func get_stat_key() -> String:
	return "boat_rally"

func get_announcement_text() -> String:
	if time_elapsed_s < 2.2:
		return "SPACE / A TIPPEN ZUM PADDELN!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt

	var active_count := 0
	for id in boats:
		var b: Boat = boats[id]
		if b.finished:
			continue
		active_count += 1

		if b.stun_timer > 0.0:
			b.stun_timer = maxf(0.0, b.stun_timer - dt)
			b.speed = move_toward(b.speed, 0.5, WATER_DRAG * 2.0 * dt)
			b.paddle_queued = false
		else:
			if b.paddle_queued:
				b.speed = minf(MAX_SPEED, b.speed + PADDLE_IMPULSE)
				boat_paddled.emit(id)
			b.paddle_queued = false
			var target_cruise := CRUISE_SPEED + b.throttle_input * 5.0
			b.speed = move_toward(b.speed, target_cruise, WATER_DRAG * dt)
			b.x = clampf(b.x + b.steer_input * STEER_SPEED * dt, -RIVER_HALF_W + 0.65, RIVER_HALF_W - 0.65)

		b.progress += b.speed * dt

		# Mine collision
		for i in range(mines.size() - 1, -1, -1):
			var m := mines[i]
			if absf(b.progress - m.z) < MINE_HIT_RADIUS and absf(b.x - m.x) < MINE_HIT_RADIUS:
				b.stun_timer = STUN_DURATION
				b.speed = 0.5
				var mid := m.id
				mines.remove_at(i)
				boat_hit.emit(id, mid)
				break

		if b.progress >= RACE_DISTANCE:
			b.progress = RACE_DISTANCE
			b.finished = true
			_finish_order.append(id)
			boat_finished.emit(id)

	if _finish_order.size() >= boats.size() or (_finish_order.size() >= boats.size() - 1 and boats.size() > 1) or time_elapsed_s >= time_limit_s:
		_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var place := 1
	for id in _finish_order:
		boats[id].placement = place
		place += 1
	var remaining: Array[int] = []
	for id in boats:
		if not boats[id].finished:
			remaining.append(id)
	remaining.sort_custom(func(a: int, b: int) -> bool: return boats[a].progress > boats[b].progress)
	for id in remaining:
		boats[id].placement = place
		place += 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in boats:
		if boats[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in boats:
		s[id] = get_player_score(id)
	return s
