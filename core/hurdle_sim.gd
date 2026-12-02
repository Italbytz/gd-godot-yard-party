class_name HurdleSim
extends MinigameBase
## Clean-Room Simulation für Hurdle (SuperTuxParty-inspiriert).
## 4 Spieler rennen auf einer vorwärts scrollenden Bahn und springen über entgegenkommende Hürden.

signal player_jumped(id: int)
signal player_hit(id: int)
signal player_eliminated(id: int)
signal round_ended(winner_ids: Array[int])

const TRACK_HALF_W := 5.0
const TRACK_MIN_Z := -4.0
const TRACK_MAX_Z := 5.5
const SPAWN_Z := -18.0
const DESPAWN_Z := 9.0
const GRAVITY := 24.0
const JUMP_VEL := 9.4
const MOVE_SPEED := 6.8

class Runner:
	var id: int
	var pos: Vector2 = Vector2.ZERO # x, z
	var y: float = 0.0
	var vel_y: float = 0.0
	var vel_z: float = 0.0
	var alive: bool = true
	var placement: int = 0
	var jumps_cleared: int = 0
	var input_dir: Vector2 = Vector2.ZERO
	var jump_queued: bool = false

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

class Hurdle:
	var id: int
	var x_center: float
	var half_w: float
	var z: float
	var height: float = 1.05
	var hit_players: Dictionary = {}

	func _init(p_id: int, p_x: float, p_hw: float, p_z: float) -> void:
		id = p_id
		x_center = p_x
		half_w = p_hw
		z = p_z

var runners: Dictionary = {}
var hurdles: Array[Hurdle] = []
var scroll_speed: float = 7.5
var _next_hurdle_id: int = 1
var _spawn_timer: float = 0.9
var _eliminated_order: Array[int] = []
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 45.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	runners.clear()
	hurdles.clear()
	_eliminated_order.clear()
	scroll_speed = 7.5
	_spawn_timer = 0.9
	for i in range(count):
		var x := -3.0 + float(i) * 2.0
		runners[i + 1] = Runner.new(i + 1, Vector2(x, 0.5))

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var r: Runner = runners.get(player_id)
	if r != null and r.alive:
		r.input_dir = move.limit_length(1.0)
		if action_a_just:
			r.jump_queued = true

func get_player_alive(player_id: int) -> bool:
	var r: Runner = runners.get(player_id)
	return r != null and r.alive

func get_stat_key() -> String:
	return "hurdle"

func get_announcement_text() -> String:
	if scroll_speed >= 13.5:
		return "MAXIMAL-TEMPO!"
	elif scroll_speed >= 10.5:
		return "SCHNELLER!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	scroll_speed = minf(16.0, 7.5 + time_elapsed_s * 0.22)

	# 1. Spawn hurdles
	_spawn_timer -= dt
	if _spawn_timer <= 0.0:
		_spawn_hurdle_wave()
		_spawn_timer = maxf(0.75, 1.55 - time_elapsed_s * 0.02)

	# 2. Move hurdles
	for i in range(hurdles.size() - 1, -1, -1):
		var h := hurdles[i]
		h.z += scroll_speed * dt
		if h.z > DESPAWN_Z:
			hurdles.remove_at(i)

	# 3. Update runners
	for id in runners:
		var r: Runner = runners[id]
		if not r.alive:
			continue
		if r.jump_queued and r.y <= 0.02:
			r.vel_y = JUMP_VEL
			player_jumped.emit(id)
		r.jump_queued = false

		r.y += r.vel_y * dt
		if r.y > 0.0 or r.vel_y > 0.0:
			r.vel_y -= GRAVITY * dt
			if r.y <= 0.0:
				r.y = 0.0
				r.vel_y = 0.0

		r.pos.x = clampf(r.pos.x + r.input_dir.x * MOVE_SPEED * dt, -TRACK_HALF_W + 0.45, TRACK_HALF_W - 0.45)
		r.pos.y = maxf(TRACK_MIN_Z, r.pos.y + (r.input_dir.y * MOVE_SPEED * 0.75 + r.vel_z) * dt)
		r.vel_z = move_toward(r.vel_z, 0.0, 18.0 * dt)

		# Hurdle collision / clear check
		for h in hurdles:
			if h.hit_players.has(id):
				continue
			if absf(r.pos.y - h.z) < 0.55 and absf(r.pos.x - h.x_center) <= h.half_w + 0.35:
				if r.y < h.height - 0.12:
					h.hit_players[id] = true
					r.vel_z = scroll_speed * 1.15
					player_hit.emit(id)
				elif r.pos.y > h.z + 0.15:
					h.hit_players[id] = true
					r.jumps_cleared += 1

		if r.pos.y > TRACK_MAX_Z:
			r.alive = false
			_eliminated_order.append(id)
			player_eliminated.emit(id)

	var alive_count := 0
	for id in runners:
		if runners[id].alive:
			alive_count += 1
	if alive_count <= 1 or time_elapsed_s >= time_limit_s:
		_finish_round()

func _spawn_hurdle_wave() -> void:
	var mode := _rng.randi_range(0, 2)
	if mode == 0:
		# Full-width hurdle
		hurdles.append(Hurdle.new(_next_hurdle_id, 0.0, TRACK_HALF_W, SPAWN_Z))
		_next_hurdle_id += 1
	elif mode == 1:
		# Left or right half hurdle
		var side := -2.2 if _rng.randf() < 0.5 else 2.2
		hurdles.append(Hurdle.new(_next_hurdle_id, side, 2.6, SPAWN_Z))
		_next_hurdle_id += 1
	else:
		# Two staggered hurdles
		hurdles.append(Hurdle.new(_next_hurdle_id, -2.5, 2.1, SPAWN_Z))
		_next_hurdle_id += 1
		hurdles.append(Hurdle.new(_next_hurdle_id, 2.5, 2.1, SPAWN_Z - 3.2))
		_next_hurdle_id += 1

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var alive_ids: Array[int] = []
	for id in runners:
		if runners[id].alive:
			alive_ids.append(id)
	alive_ids.sort_custom(func(a, b): return runners[a].pos.y < runners[b].pos.y)
	for idx in range(alive_ids.size()):
		runners[alive_ids[idx]].placement = 1 if idx == 0 else idx + 1
	var place := runners.size()
	for id in _eliminated_order:
		runners[id].placement = place
		place -= 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in runners:
		if runners[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in runners:
		match runners[id].placement:
			1: s[id] = 100
			2: s[id] = 60
			3: s[id] = 30
			_: s[id] = 10
	return s
