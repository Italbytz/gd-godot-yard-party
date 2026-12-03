class_name LaserLeapSim
extends MinigameBase
## Clean-Room Simulation für Laser Leap (Hot Rope Jump / Mario Party).
## 4 Spieler stehen auf einer Neon-Plattform und springen über einen rotierenden Laserstrahl.

signal player_jumped(id: int)
signal player_eliminated(id: int)
signal round_ended(winner_ids: Array[int])

const ARENA_RADIUS := 5.2
const BEAM_RADIUS := 5.1
const BEAM_HEIGHT := 0.72
const GRAVITY := 24.0
const JUMP_VEL := 9.2

class Jumper:
	var id: int
	var pos: Vector2
	var y: float = 0.0
	var vel_y: float = 0.0
	var alive: bool = true
	var jumps_cleared: int = 0
	var placement: int = 0
	var jump_queued: bool = false

	func _init(p_id: int, p_pos: Vector2) -> void:
		id = p_id
		pos = p_pos

var jumpers: Dictionary = {}
var beam_angle: float = 0.0
var beam_speed: float = 1.9
var _eliminated_order: Array[int] = []

func _init(player_count: int = 4) -> void:
	time_limit_s = 40.0
	setup_players(player_count)

func setup_players(count: int) -> void:
	jumpers.clear()
	_eliminated_order.clear()
	beam_angle = 0.0
	beam_speed = 1.9
	for i in range(count):
		var a := (TAU / float(count)) * float(i) + PI * 0.25
		jumpers[i + 1] = Jumper.new(i + 1, Vector2(cos(a), sin(a)) * 3.1)

func set_player_input(player_id: int, _move: Vector2, _action_a: bool = false, action_a_just: bool = false, _action_b_just: bool = false) -> void:
	var j: Jumper = jumpers.get(player_id)
	if j != null and j.alive and action_a_just:
		j.jump_queued = true

func get_player_alive(player_id: int) -> bool:
	var j: Jumper = jumpers.get(player_id)
	return j != null and j.alive

func get_player_score(player_id: int) -> int:
	var j: Jumper = jumpers.get(player_id)
	return j.jumps_cleared * 10 if j != null else 0

func get_stat_key() -> String:
	return "laser_leap"

func get_announcement_text() -> String:
	if beam_speed >= 3.4:
		return "LASER MAX-TEMPO!"
	elif beam_speed >= 2.6:
		return "SCHNELLER!"
	return ""

func update(dt: float) -> void:
	if state != State.RUNNING:
		return
	time_elapsed_s += dt
	beam_speed = minf(4.2, 1.9 + time_elapsed_s * 0.065)
	var prev_angle := beam_angle
	beam_angle = fmod(beam_angle + beam_speed * dt, TAU)

	for id in jumpers:
		var j: Jumper = jumpers[id]
		if not j.alive:
			continue
		if j.jump_queued and j.y <= 0.02:
			j.vel_y = JUMP_VEL
			player_jumped.emit(id)
		j.jump_queued = false

		j.y += j.vel_y * dt
		if j.y > 0.0 or j.vel_y > 0.0:
			j.vel_y -= GRAVITY * dt
		if j.y <= 0.0:
			j.y = 0.0
			j.vel_y = 0.0

		# Check if laser swept past jumper's angle
		var p_angle := fposmod(atan2(j.pos.y, j.pos.x), TAU)
		var d_prev := fposmod(p_angle - prev_angle, TAU)
		var step := fposmod(beam_angle - prev_angle, TAU)
		if d_prev <= step + 0.04 and step > 0.0:
			if j.y < BEAM_HEIGHT:
				j.alive = false
				_eliminated_order.append(id)
				player_eliminated.emit(id)
			else:
				j.jumps_cleared += 1

	var alive_count := 0
	for id in jumpers:
		if jumpers[id].alive:
			alive_count += 1
	if alive_count <= 1 or time_elapsed_s >= time_limit_s:
		_finish_round()

func _finish_round() -> void:
	if state == State.FINISHED:
		return
	state = State.FINISHED
	for id in jumpers:
		if jumpers[id].alive:
			jumpers[id].placement = 1
	var place := jumpers.size()
	for id in _eliminated_order:
		jumpers[id].placement = place
		place -= 1
	round_ended.emit(get_winner_ids())

func get_winner_ids() -> Array[int]:
	var w: Array[int] = []
	for id in jumpers:
		if jumpers[id].placement == 1:
			w.append(id)
	return w

func get_scores() -> Dictionary:
	var s: Dictionary = {}
	for id in jumpers:
		s[id] = get_player_score(id)
	return s
