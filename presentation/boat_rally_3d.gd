class_name BoatRally3D
extends Node3D
## 3D-Bühne für Boat Rally im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const BoatRallySim = preload("res://core/boat_rally_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: BoatRallySim
var _boat_nodes: Dictionary = {}
var _boat_boost: Dictionary = {}
var _mine_nodes: Dictionary = {}
var _camera: Camera3D
var _time_s: float = 0.0

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.02, 0.04, 0.09), Color(0.15, 0.85, 1.0))

	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 9.5, 9.0)
	_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.0, -5.0), Vector3.UP)
	add_child(_camera)

	var course_len := BoatRallySim.RACE_DISTANCE + 12.0
	var river := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(BoatRallySim.RIVER_HALF_W * 2.0, 0.4, course_len)
	river.mesh = rm
	river.position = Vector3(0.0, -0.25, -BoatRallySim.RACE_DISTANCE * 0.5 + 1.0)
	river.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.04, 0.16, 0.28), Vector3(3.0, 14.0, 1.0))
	add_child(river)

	MinigameStageKit.add_neon_border(self, Vector3(0.0, 0.0, -BoatRallySim.RACE_DISTANCE * 0.5 + 1.0), Vector2(BoatRallySim.RIVER_HALF_W * 2.0, course_len), Color(0.15, 0.90, 1.0))

	# Finish line bar
	var finish := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(BoatRallySim.RIVER_HALF_W * 2.0, 0.12, 0.65)
	finish.mesh = fm
	finish.position = Vector3(0.0, 0.02, -BoatRallySim.RACE_DISTANCE)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.25, 1.0, 0.55)
	fmat.emission_enabled = true
	fmat.emission = Color(0.20, 1.0, 0.50)
	fmat.emission_energy_multiplier = 2.0
	finish.material_override = fmat
	add_child(finish)

func bind(sim: MinigameBase) -> void:
	_sim = sim as BoatRallySim
	_sim.boat_paddled.connect(_on_boat_paddled)
	_sim.boat_hit.connect(_on_boat_hit)

	for id in _sim.boats:
		var b: BoatRallySim.Boat = _sim.boats[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var root := Node3D.new()

		var hull := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.95, 0.34, 1.85)
		hull.mesh = hm
		hull.position.y = 0.14
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = col.darkened(0.25)
		hmat.emission_enabled = true
		hmat.emission = col
		hmat.emission_energy_multiplier = 0.55
		hull.material_override = hmat
		root.add_child(hull)

		var bow := MeshInstance3D.new()
		var bm := PrismMesh.new()
		bm.size = Vector3(0.92, 0.65, 0.32)
		bow.mesh = bm
		bow.rotation.x = -PI * 0.5
		bow.position = Vector3(0.0, 0.15, -1.22)
		bow.material_override = hmat
		root.add_child(bow)

		var av := MinigameAvatar.create_avatar(id, 0.36, col)
		av.rotation.y = PI
		av.position = Vector3(0.0, 0.25, 0.1)
		root.add_child(av)

		root.position = Vector3(b.x, 0.0, -b.progress)
		add_child(root)
		_boat_nodes[id] = root

	var mine_mat := StandardMaterial3D.new()
	mine_mat.albedo_color = Color(1.0, 0.22, 0.18)
	mine_mat.emission_enabled = true
	mine_mat.emission = Color(1.0, 0.20, 0.12)
	mine_mat.emission_energy_multiplier = 2.1

	for m in _sim.mines:
		var mn := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.45
		sm.height = 0.9
		mn.mesh = sm
		mn.material_override = mine_mat
		mn.position = Vector3(m.x, 0.25, -m.z)
		add_child(mn)
		_mine_nodes[m.id] = mn

func _on_boat_paddled(boat_id: int) -> void:
	_boat_boost[boat_id] = 0.22

func _on_boat_hit(_boat_id: int, mine_id: int) -> void:
	var mn: Node3D = _mine_nodes.get(mine_id)
	if mn:
		mn.queue_free()
		_mine_nodes.erase(mine_id)

func _process(delta: float) -> void:
	if _sim == null:
		return
	_time_s += delta

	var min_prog := BoatRallySim.RACE_DISTANCE
	var any_active := false
	for id in _sim.boats:
		var b: BoatRallySim.Boat = _sim.boats[id]
		var node: Node3D = _boat_nodes.get(id)
		if not b.finished:
			min_prog = minf(min_prog, b.progress)
			any_active = true
		if node:
			node.position = Vector3(b.x, sin(_time_s * 4.5 + float(id)) * 0.05, -b.progress)
			if b.stun_timer > 0.0:
				node.rotation.y += 10.0 * delta
				node.rotation.z = 0.0
			else:
				node.rotation.y = lerpf(node.rotation.y, 0.0, clampf(8.0 * delta, 0.0, 1.0))
				node.rotation.z = lerpf(node.rotation.z, -b.steer_input * 0.18, clampf(8.0 * delta, 0.0, 1.0))
			var boost_t: float = float(_boat_boost.get(id, 0.0))
			if boost_t > 0.0:
				boost_t = maxf(0.0, boost_t - delta)
				_boat_boost[id] = boost_t
				var s := 1.0 + boost_t * 0.65
				node.scale = Vector3(1.0, 1.0, s)
			else:
				node.scale = Vector3.ONE

	for mid in _mine_nodes:
		var mn: Node3D = _mine_nodes[mid]
		mn.position.y = 0.25 + sin(_time_s * 3.2 + float(mid)) * 0.08

	var cam_prog := min_prog if any_active else BoatRallySim.RACE_DISTANCE - 6.0
	if _camera:
		var target_cam := Vector3(0.0, 9.5, -cam_prog + 8.5)
		_camera.position = _camera.position.lerp(target_cam, clampf(4.5 * delta, 0.0, 1.0))
		_camera.look_at(Vector3(0.0, 0.0, -cam_prog - 6.5), Vector3.UP)
