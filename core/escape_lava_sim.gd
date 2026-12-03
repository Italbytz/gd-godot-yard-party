class_name EscapeLavaSim
extends MinigameBase
## Clean-Room Simulation für Escape from Lava (SuperTuxParty-inspiriert).
## 4 Spieler rennen Etage für Etage durch 3 Türen (2 offen, 1 versperrt) vor steigender Lava.

signal door_tested(floor_idx: int, door_idx: int, is_open: bool)
signal player_eliminated(id: int)
signal player_escaped(id: int)
signal round_ended(winner_ids: Array[int])

const FLOOR_COUNT := 4
const FLOOR_HEIGHT := 3.0
const DOOR_XS := [-3.0, 0.0, 3.0]
const DOOR_Z := -2.4
const ARENA_HALF_W := 4.8
const ARENA_MAX_Z := 3.2
const MOVE_SPEED := 6.6

class Climber:
	var id: int
	var floor_idx: int = 0
	var pos: Vector2 = Vector2.ZERO # x, z on current floor
	var alive: bool = true
	var escaped: bool = false
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

var climbers: Dictionary = {}
var locked_doors: Array[int] = [] # floor_idx -> locked door index (0..2)
var revealed_doors: Dictionary = {} # "floor_door" -> bool (is_open)
var lava_y: float = -2.8
var lava_speed: float = 0.48
var _escaped_order: Array[int] = []
var _eliminated_order: Array[int] = []
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 45.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	climbers.clear()
	locked_doors.clear()
	revealed_doors.clear()
	_escaped_order.clear()
	_eliminated_order.clear()
	lava_y = -2.8
	for _f in range(FLOOR_COUNT):
		locked_doors.append(_rng.randi_range(0, 2))
	for i in range(count):
		var x := -2.4 + float(i) * 1.6
		climbers[i + 1] = Climber.new(i + 1, Vector2(x, 1.8))

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, _action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var c: Climber = climbers.get(player_id)
	if c != null and c.alive and not c.escaped:
		c.input_dir = move.limit_length(1.0)

func get_player_alive(player_id: int) -> bool:
	var c: Climber = climbers.get(player_id)
	return c != null and c.alive

const ESCAPE_BONUSES: Array[int] = [30, 15, 5, 0]

func get_player_score(player_id: int) -> int:
	var c: Climber = climbers.get(player_id)
	if c == null:
		return 0
	if c.escaped:
		var idx := _escaped_order.find(player_id)
		var bonus: int = ESCAPE_BONUSES[idx] if (idx >= 0 and idx < ESCAPE_BONUSES.size()) else 0
		return FLOOR_COUNT * 25 + bonus
	return c.floor_idx * 25

func get_stat_key() -> String:
	return "escape_lava"

func get_announcement_text() -> String:
	if lava_y > 2.5:
		return "LAVA STEIGT SCHNELL!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	lava_y += lava_speed * dt

	for id in climbers:
		var c: Climber = climbers[id]
		if not c.alive or c.escaped:
			continue

		var floor_y := float(c.floor_idx) * FLOOR_HEIGHT
		if lava_y >= floor_y + 0.15:
			c.alive = false
			_eliminated_order.append(id)
			player_eliminated.emit(id)
			continue

		c.pos.x = clampf(c.pos.x + c.input_dir.x * MOVE_SPEED * dt, -ARENA_HALF_W + 0.4, ARENA_HALF_W - 0.4)
		c.pos.y = clampf(c.pos.y + c.input_dir.y * MOVE_SPEED * dt, DOOR_Z - 0.2, ARENA_MAX_Z)

		# Door check
		if c.pos.y <= DOOR_Z + 0.35:
			for d_idx in range(3):
				if absf(c.pos.x - DOOR_XS[d_idx]) <= 0.78:
					var is_open := (d_idx != locked_doors[c.floor_idx])
					var key := "%d_%d" % [c.floor_idx, d_idx]
					if not revealed_doors.has(key):
						revealed_doors[key] = is_open
						door_tested.emit(c.floor_idx, d_idx, is_open)
					if is_open:
						c.floor_idx += 1
						c.pos.y = 2.0
						if c.floor_idx >= FLOOR_COUNT:
							c.escaped = true
							_escaped_order.append(id)
							player_escaped.emit(id)
					else:
						c.pos.y = DOOR_Z + 0.85
					break

	var active_count := 0
	for id in climbers:
		if climbers[id].alive and not climbers[id].escaped:
			active_count += 1
	if active_count == 0 or time_elapsed_s >= time_limit_s:
		_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var place := 1
	for id in _escaped_order:
		climbers[id].placement = place
		place += 1
	var remaining: Array[int] = []
	for id in climbers:
		if climbers[id].alive and not climbers[id].escaped:
			remaining.append(id)
	remaining.sort_custom(func(a, b):
		if climbers[a].floor_idx != climbers[b].floor_idx:
			return climbers[a].floor_idx > climbers[b].floor_idx
		return climbers[a].pos.y < climbers[b].pos.y
	)
	for id in remaining:
		climbers[id].placement = place
		place += 1
	var elim_place := climbers.size()
	for id in _eliminated_order:
		climbers[id].placement = elim_place
		elim_place -= 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in climbers:
		if climbers[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in climbers:
		s[id] = get_player_score(id)
	return s
