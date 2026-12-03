class_name HauntedDreamsSim
extends MinigameBase
## Clean-Room Simulation für Haunted Dreams (SuperTuxParty-inspiriert).
## 4 Spieler schützen den Traumkern in der Mitte und vertreiben heranschwebende Neon-Phantome.

signal ghost_spawned(ghost_id: int)
signal ghost_banished(player_id: int, ghost_id: int, points: int)
signal pulse_triggered(player_id: int)
signal core_hit(ghost_id: int)
signal round_ended(winner_ids: Array[int])

const ARENA_RADIUS := 8.2
const CORE_RADIUS := 1.4
const MOVE_SPEED := 7.0
const BANISH_RADIUS := 1.15
const PULSE_RADIUS := 2.05
const PULSE_COOLDOWN := 1.4
const MAX_GHOSTS := 8

class Guardian:
	var id: int
	var pos: Vector2
	var score: int = 0
	var pulse_cd: float = 0.0
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO
	var pulse_queued: bool = false

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

class GhostEntity:
	var id: int
	var pos: Vector2
	var speed: float
	var value: int

	func _init(p_id: int, p_pos: Vector2, p_speed: float, p_val: int) -> void:
		id = p_id
		pos = p_pos
		speed = p_speed
		value = p_val

var guardians: Dictionary = {}
var ghosts: Array[GhostEntity] = []
var _next_ghost_id: int = 1
var _spawn_timer: float = 0.35
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 35.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	guardians.clear()
	ghosts.clear()
	_next_ghost_id = 1
	_spawn_timer = 0.25
	for i in range(count):
		var a := (TAU / float(count)) * float(i) + PI * 0.25
		guardians[i + 1] = Guardian.new(i + 1, Vector2(cos(a), sin(a)) * 3.0)
	for _k in range(3):
		_spawn_ghost()

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var g: Guardian = guardians.get(player_id)
	if g != null:
		g.input_dir = move.limit_length(1.0)
		if action_a_just:
			g.pulse_queued = true

func get_player_score(player_id: int) -> int:
	var g: Guardian = guardians.get(player_id)
	return g.score if g != null else 0

func get_stat_key() -> String:
	return "haunted_dreams"

func get_announcement_text() -> String:
	if time_elapsed_s < 1.3:
		return "PHANTOME VERTREIBEN!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	if time_elapsed_s >= time_limit_s:
		_finish_round()
		return

	_spawn_timer -= dt
	if _spawn_timer <= 0.0 and ghosts.size() < MAX_GHOSTS:
		_spawn_ghost()
		_spawn_timer = maxf(0.55, 1.15 - time_elapsed_s * 0.015)

	# Move guardians & handle pulse
	for id in guardians:
		var g: Guardian = guardians[id]
		g.pulse_cd = maxf(0.0, g.pulse_cd - dt)
		g.pos += g.input_dir * MOVE_SPEED * dt
		var r := g.pos.length()
		if r > ARENA_RADIUS - 0.55:
			g.pos = g.pos.normalized() * (ARENA_RADIUS - 0.55)
		elif r < CORE_RADIUS + 0.45 and r > 0.001:
			g.pos = g.pos.normalized() * (CORE_RADIUS + 0.45)

		var hit_r := BANISH_RADIUS
		if g.pulse_queued and g.pulse_cd <= 0.0:
			g.pulse_cd = PULSE_COOLDOWN
			hit_r = PULSE_RADIUS
			pulse_triggered.emit(id)
		g.pulse_queued = false

		for i in range(ghosts.size() - 1, -1, -1):
			var gh := ghosts[i]
			if g.pos.distance_to(gh.pos) <= hit_r:
				g.score += gh.value
				var gid := gh.id
				var pts := gh.value
				ghosts.remove_at(i)
				ghost_banished.emit(id, gid, pts)

	# Move ghosts toward central core (0, 0)
	for i in range(ghosts.size() - 1, -1, -1):
		var gh := ghosts[i]
		var dist := gh.pos.length()
		if dist <= CORE_RADIUS:
			var gid := gh.id
			ghosts.remove_at(i)
			core_hit.emit(gid)
		elif dist > 0.001:
			gh.pos -= gh.pos.normalized() * gh.speed * dt

func _spawn_ghost() -> void:
	var ang := _rng.randf_range(0.0, TAU)
	var pos := Vector2(cos(ang), sin(ang)) * (ARENA_RADIUS - 0.3)
	var is_gold := _rng.randf() < 0.22
	var spd := (_rng.randf_range(2.6, 3.3) if is_gold else _rng.randf_range(1.8, 2.5)) + time_elapsed_s * 0.025
	var val := 25 if is_gold else 10
	var gh := GhostEntity.new(_next_ghost_id, pos, spd, val)
	_next_ghost_id += 1
	ghosts.append(gh)
	ghost_spawned.emit(gh.id)

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var sorted_ids: Array[int] = []
	for id in guardians:
		sorted_ids.append(id)
	sorted_ids.sort_custom(func(a: int, b: int) -> bool: return guardians[a].score > guardians[b].score)
	var place := 1
	for i in range(sorted_ids.size()):
		if i > 0 and guardians[sorted_ids[i]].score < guardians[sorted_ids[i - 1]].score:
			place = i + 1
		guardians[sorted_ids[i]].placement = place
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in guardians:
		if guardians[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in guardians:
		s[id] = guardians[id].score
	return s
