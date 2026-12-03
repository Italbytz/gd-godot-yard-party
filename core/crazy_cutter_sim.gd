class_name CrazyCutterSim
extends MinigameBase
## Clean-Room Simulation für Crazy Cutter (Mario-Party-inspiriert).
## 4 Spieler fahren auf eigenen Pads eine Neon-Kontur (Stern, Diamant, Herz) möglichst genau ab.

signal trail_added(player_id: int, local_pos: Vector2)
signal round_ended(winner_ids: Array[int])

const PAD_CENTERS: Array[Vector2] = [
	Vector2(-4.2, -3.1),
	Vector2(4.2, -3.1),
	Vector2(-4.2, 3.1),
	Vector2(4.2, 3.1)
]
const PAD_HALF_W := 3.4
const PAD_HALF_D := 2.6
const MOVE_SPEED := 4.4
const COVER_RADIUS := 0.42
const CONTOUR_POINTS := 32

class Cutter:
	var id: int
	var pos: Vector2 # local to player's pad
	var covered: PackedByteArray = PackedByteArray()
	var covered_count: int = 0
	var off_track_penalty: float = 0.0
	var score: int = 0
	var placement: int = 0
	var input_dir: Vector2 = Vector2.ZERO
	var last_trail_pos: Vector2 = Vector2.ZERO

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos
		last_trail_pos = p_pos
		covered.resize(CONTOUR_POINTS)
		covered.fill(0)

var cutters: Dictionary = {}
var contour: Array[Vector2] = []
var shape_name: String = "STERN"
var _rng: RandomNumberGenerator

func _init(player_count: int = 4, rng: RandomNumberGenerator = null) -> void:
	time_limit_s = 28.0
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()
	setup_players(player_count)

func setup_players(count: int) -> void:
	cutters.clear()
	_build_contour(_rng.randi_range(0, 2))
	var start_pt := contour[0] if not contour.is_empty() else Vector2.ZERO
	for i in range(count):
		cutters[i + 1] = Cutter.new(i + 1, start_pt)

func _build_contour(kind: int) -> void:
	contour.clear()
	var verts: Array[Vector2] = []
	match kind:
		0:
			shape_name = "STERN"
			for k in range(10):
				var a := -PI * 0.5 + float(k) * (TAU / 10.0)
				var r := 2.05 if (k % 2 == 0) else 0.92
				verts.append(Vector2(cos(a) * r, sin(a) * r))
		1:
			shape_name = "DIAMANT"
			verts = [
				Vector2(0.0, -2.0),
				Vector2(2.2, -0.3),
				Vector2(0.0, 2.0),
				Vector2(-2.2, -0.3)
			]
		_:
			shape_name = "KREUZ"
			verts = [
				Vector2(-0.7, -2.0), Vector2(0.7, -2.0),
				Vector2(0.7, -0.7), Vector2(2.1, -0.7),
				Vector2(2.1, 0.7), Vector2(0.7, 0.7),
				Vector2(0.7, 2.0), Vector2(-0.7, 2.0),
				Vector2(-0.7, 0.7), Vector2(-2.1, 0.7),
				Vector2(-2.1, -0.7), Vector2(-0.7, -0.7)
			]

	# Sample CONTOUR_POINTS evenly around closed polygon
	var total_len := 0.0
	var seg_lens: Array[float] = []
	for i in range(verts.size()):
		var l := verts[i].distance_to(verts[(i + 1) % verts.size()])
		seg_lens.append(l)
		total_len += l

	for s in range(CONTOUR_POINTS):
		var target_d := (float(s) / float(CONTOUR_POINTS)) * total_len
		var acc := 0.0
		for i in range(verts.size()):
			var l := seg_lens[i]
			if acc + l >= target_d or i == verts.size() - 1:
				var t := clampf((target_d - acc) / maxf(0.001, l), 0.0, 1.0)
				contour.append(verts[i].lerp(verts[(i + 1) % verts.size()], t))
				break
			acc += l

func set_player_input(player_id: int, move: Vector2, _action_a: bool = false, _action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var c: Cutter = cutters.get(player_id)
	if c != null:
		c.input_dir = move.limit_length(1.0)

func get_player_score(player_id: int) -> int:
	var c: Cutter = cutters.get(player_id)
	return c.score if c != null else 0

func get_stat_key() -> String:
	return "crazy_cutter"

func get_announcement_text() -> String:
	if time_elapsed_s < 1.5:
		return "FORM AUSSCHNEIDEN: %s!" % shape_name
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	if time_elapsed_s >= time_limit_s:
		_finish_round()
		return

	var all_done := true
	for id in cutters:
		var c: Cutter = cutters[id]
		if c.input_dir.length_squared() > 0.01:
			c.pos.x = clampf(c.pos.x + c.input_dir.x * MOVE_SPEED * dt, -PAD_HALF_W + 0.35, PAD_HALF_W - 0.35)
			c.pos.y = clampf(c.pos.y + c.input_dir.y * MOVE_SPEED * dt, -PAD_HALF_D + 0.35, PAD_HALF_D - 0.35)

			if c.pos.distance_to(c.last_trail_pos) >= 0.18:
				c.last_trail_pos = c.pos
				trail_added.emit(id, c.pos)

			var min_d := 999.0
			for i in range(contour.size()):
				var d := c.pos.distance_to(contour[i])
				if d < min_d:
					min_d = d
				if d <= COVER_RADIUS and c.covered[i] == 0:
					c.covered[i] = 1
					c.covered_count += 1
			if min_d > COVER_RADIUS:
				c.off_track_penalty += (min_d - COVER_RADIUS) * 4.5 * dt

		var pct := (float(c.covered_count) / float(CONTOUR_POINTS)) * 100.0 - c.off_track_penalty
		c.score = clampi(int(round(pct)), 0, 100)
		if c.covered_count < CONTOUR_POINTS:
			all_done = false

	if all_done:
		_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	var sorted_ids: Array[int] = []
	for id in cutters:
		sorted_ids.append(id)
	sorted_ids.sort_custom(func(a: int, b: int) -> bool: return cutters[a].score > cutters[b].score)
	var place := 1
	for i in range(sorted_ids.size()):
		if i > 0 and cutters[sorted_ids[i]].score < cutters[sorted_ids[i - 1]].score:
			place = i + 1
		cutters[sorted_ids[i]].placement = place
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in cutters:
		if cutters[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in cutters:
		s[id] = cutters[id].score
	return s
