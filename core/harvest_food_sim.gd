class_name HarvestFoodSim
extends MinigameBase
## Clean-Room Simulation für Harvest Food (SuperTuxParty-inspiriert).
## 4 Spieler sammeln Energiekristalle in der Arena ein und bringen sie in ihre Zielzone.

signal item_picked(player_id: int, item_id: int)
signal item_scored(player_id: int, points: int)
signal item_dropped(player_id: int)
signal round_ended(winner_ids: Array[int])

const ARENA_HALF_W := 5.6
const ARENA_HALF_D := 4.2
const MOVE_SPEED := 6.6
const PICKUP_RADIUS := 0.85
const BUMP_RADIUS := 1.05
const MAX_ITEMS := 6

const GOAL_POSITIONS: Array[Vector2] = [
	Vector2(-4.4, 3.0),
	Vector2(4.4, 3.0),
	Vector2(-4.4, -3.0),
	Vector2(4.4, -3.0)
]

class Harvester:
	var id: int
	var pos: Vector2
	var carrying_value: int = 0 # 0 = empty, 1 = normal, 3 = golden
	var score: int = 0
	var bump_cooldown: float = 0.0
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

class HarvestItem:
	var id: int
	var pos: Vector2
	var value: int

	func _init(p_id: int, p_pos: Vector2, p_val: int) -> void:
		id = p_id
		pos = p_pos
		value = p_val

var harvesters: Dictionary = {}
var items: Array[HarvestItem] = []
var _next_item_id: int = 1
var _spawn_timer: float = 0.4
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 35.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	harvesters.clear()
	items.clear()
	_spawn_timer = 0.2
	for i in range(count):
		var g := GOAL_POSITIONS[i % GOAL_POSITIONS.size()]
		harvesters[i + 1] = Harvester.new(i + 1, g * 0.72)
	for _k in range(4):
		_spawn_item()

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, _action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var h: Harvester = harvesters.get(player_id)
	if h != null:
		h.input_dir = move.limit_length(1.0)

func get_player_score(player_id: int) -> int:
	var h: Harvester = harvesters.get(player_id)
	return h.score if h != null else 0

func get_player_meter(player_id: int) -> float:
	var h: Harvester = harvesters.get(player_id)
	return 1.0 if (h != null and h.carrying_value > 0) else 0.35

func get_stat_key() -> String:
	return "harvest"

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	if time_elapsed_s >= time_limit_s:
		_finish_round()
		return

	_spawn_timer -= dt
	if _spawn_timer <= 0.0 and items.size() < MAX_ITEMS:
		_spawn_item()
		_spawn_timer = 1.15

	for id in harvesters:
		var h: Harvester = harvesters[id]
		h.bump_cooldown = maxf(0.0, h.bump_cooldown - dt)
		var spd := MOVE_SPEED * (0.86 if h.carrying_value > 0 else 1.0)
		h.pos.x = clampf(h.pos.x + h.input_dir.x * spd * dt, -ARENA_HALF_W + 0.45, ARENA_HALF_W - 0.45)
		h.pos.y = clampf(h.pos.y + h.input_dir.y * spd * dt, -ARENA_HALF_D + 0.45, ARENA_HALF_D - 0.45)

		if h.carrying_value == 0 and h.bump_cooldown <= 0.0:
			for i in range(items.size() - 1, -1, -1):
				if h.pos.distance_to(items[i].pos) <= PICKUP_RADIUS:
					var it := items[i]
					h.carrying_value = it.value
					items.remove_at(i)
					item_picked.emit(id, it.id)
					break
		elif h.carrying_value > 0:
			var goal := GOAL_POSITIONS[(id - 1) % GOAL_POSITIONS.size()]
			if h.pos.distance_to(goal) <= 1.15:
				var pts := h.carrying_value
				h.score += pts
				h.carrying_value = 0
				item_scored.emit(id, pts)

	# Bump steals / drops carried item
	var ids := harvesters.keys()
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Harvester = harvesters[ids[i]]
			var b: Harvester = harvesters[ids[j]]
			var d := a.pos.distance_to(b.pos)
			if d < BUMP_RADIUS and d > 0.001:
				var push := (b.pos - a.pos).normalized() * 0.45
				a.pos -= push
				b.pos += push
				if a.carrying_value > 0 and a.bump_cooldown <= 0.0:
					_drop_item(a)
				if b.carrying_value > 0 and b.bump_cooldown <= 0.0:
					_drop_item(b)

func _drop_item(h: Harvester) -> void:
	items.append(HarvestItem.new(_next_item_id, h.pos + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)), h.carrying_value))
	_next_item_id += 1
	h.carrying_value = 0
	h.bump_cooldown = 0.75
	item_dropped.emit(h.id)

func _spawn_item() -> void:
	var px := _rng.randf_range(-2.8, 2.8)
	var pz := _rng.randf_range(-2.2, 2.2)
	var val := 3 if _rng.randf() < 0.22 else 1
	items.append(HarvestItem.new(_next_item_id, Vector2(px, pz), val))
	_next_item_id += 1

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var sorted_ids: Array[int] = []
	for id in harvesters:
		sorted_ids.append(id)
	sorted_ids.sort_custom(func(a, b): return harvesters[a].score > harvesters[b].score)
	var place := 1
	for i in range(sorted_ids.size()):
		if i > 0 and harvesters[sorted_ids[i]].score < harvesters[sorted_ids[i - 1]].score:
			place = i + 1
		harvesters[sorted_ids[i]].placement = place
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in harvesters:
		if harvesters[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in harvesters:
		s[id] = harvesters[id].score
	return s
