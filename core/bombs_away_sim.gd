class_name BombsAwaySim
extends MinigameBase
## Clean-Room Simulation für Bombs Away (Mario-Party-inspiriert).
## 4 Spieler balancieren auf einer schwankenden Insel unter Kanonenbeschuss.

signal bomb_launched(bomb_id: int, target: Vector2, is_mega: bool)
signal bomb_exploded(bomb_id: int, target: Vector2, is_mega: bool)
signal player_eliminated(id: int)
signal round_ended(winner_ids: Array[int])

const ISLAND_RADIUS := 6.2
const MOVE_SPEED := 6.4
const TILT_MAX := 0.34
const TILT_RETURN := 1.45
const TILT_SLIDE := 12.5

class Islander:
	var id: int
	var pos: Vector2
	var vel: Vector2 = Vector2.ZERO
	var alive: bool = true
	var survival_s: float = 0.0
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

class BombTarget:
	var id: int
	var target: Vector2
	var fuse_s: float
	var max_fuse_s: float
	var radius: float
	var is_mega: bool

	func _init(p_id: int, p_target: Vector2, p_fuse: float, p_rad: float, p_mega: bool) -> void:
		id = p_id
		target = p_target
		fuse_s = p_fuse
		max_fuse_s = p_fuse
		radius = p_rad
		is_mega = p_mega

var islanders: Dictionary = {}
var bombs: Array[BombTarget] = []
var tilt: Vector2 = Vector2.ZERO # x = tilt toward +X, y = tilt toward +Z
var _next_bomb_id: int = 1
var _spawn_timer: float = 0.9
var _eliminated_order: Array[int] = []
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 35.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	islanders.clear()
	bombs.clear()
	_eliminated_order.clear()
	tilt = Vector2.ZERO
	_next_bomb_id = 1
	_spawn_timer = 0.8
	for i in range(count):
		var a := (TAU / float(count)) * float(i) + PI * 0.25
		islanders[i + 1] = Islander.new(i + 1, Vector2(cos(a), sin(a)) * 2.2)

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, _action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var p: Islander = islanders.get(player_id)
	if p != null and p.alive:
		p.input_dir = move.limit_length(1.0)

func get_player_alive(player_id: int) -> bool:
	var p: Islander = islanders.get(player_id)
	return p != null and p.alive

func get_player_score(player_id: int) -> int:
	var p: Islander = islanders.get(player_id)
	if p == null:
		return 0
	return 100 if p.alive else int(p.survival_s * 2.5)

func get_stat_key() -> String:
	return "bombs_away"

func get_announcement_text() -> String:
	if time_elapsed_s < 1.3:
		return "KANONENKUGELN AUSWEICHEN!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt

	# Spring tilt back toward 0
	tilt = tilt.move_toward(Vector2.ZERO, TILT_RETURN * dt)

	_spawn_timer -= dt
	if _spawn_timer <= 0.0:
		_spawn_bomb()
		_spawn_timer = maxf(0.42, 1.05 - time_elapsed_s * 0.018)

	# Update bombs
	for i in range(bombs.size() - 1, -1, -1):
		var b := bombs[i]
		b.fuse_s -= dt
		if b.fuse_s <= 0.0:
			_explode_bomb(b)
			bombs.remove_at(i)

	# Update islanders
	var alive_count := 0
	for id in islanders:
		var p: Islander = islanders[id]
		if not p.alive:
			continue
		p.survival_s = time_elapsed_s
		var target_v := p.input_dir * MOVE_SPEED + tilt * TILT_SLIDE
		p.vel = p.vel.lerp(target_v, clampf(8.5 * dt, 0.0, 1.0))
		p.pos += p.vel * dt
		if p.pos.length() > ISLAND_RADIUS + 0.12:
			p.alive = false
			_eliminated_order.append(id)
			player_eliminated.emit(id)
		else:
			alive_count += 1

	# Light player-player push
	var ids := islanders.keys()
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Islander = islanders[ids[i]]
			var b: Islander = islanders[ids[j]]
			if not a.alive or not b.alive:
				continue
			var d := a.pos.distance_to(b.pos)
			if d < 0.92 and d > 0.001:
				var n := (b.pos - a.pos) / d
				var push := n * (0.92 - d) * 0.5
				a.pos -= push
				b.pos += push

	if alive_count <= 1 or time_elapsed_s >= time_limit_s:
		_finish_round()

func _spawn_bomb() -> void:
	var ang := _rng.randf_range(0.0, TAU)
	var rad := sqrt(_rng.randf()) * (ISLAND_RADIUS * 0.85)
	var tpos := Vector2(cos(ang), sin(ang)) * rad
	var mega := _rng.randf() < 0.25
	var b := BombTarget.new(_next_bomb_id, tpos, 1.45, 2.35 if mega else 1.55, mega)
	_next_bomb_id += 1
	bombs.append(b)
	bomb_launched.emit(b.id, b.target, b.is_mega)

func _explode_bomb(b: BombTarget) -> void:
	var dir := b.target.normalized() if b.target.length() > 0.1 else Vector2(1.0, 0.0)
	var tilt_imp := 0.24 if b.is_mega else 0.13
	tilt = (tilt + dir * tilt_imp).limit_length(TILT_MAX)
	for id in islanders:
		var p: Islander = islanders[id]
		if not p.alive:
			continue
		var d := p.pos.distance_to(b.target)
		if d < b.radius:
			var away := (p.pos - b.target).normalized() if d > 0.05 else dir
			var strength := (9.5 if b.is_mega else 6.8) * (1.0 - d / b.radius * 0.5)
			p.vel += away * strength
	bomb_exploded.emit(b.id, b.target, b.is_mega)

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	for id in islanders:
		if islanders[id].alive:
			islanders[id].placement = 1
	var place := islanders.size()
	for id in _eliminated_order:
		islanders[id].placement = place
		place -= 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in islanders:
		if islanders[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in islanders:
		s[id] = get_player_score(id)
	return s
