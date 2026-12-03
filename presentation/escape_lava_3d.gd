class_name EscapeLava3D
extends Node3D
## 3D-Bühne für Escape from Lava im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const EscapeLavaSim = preload("res://core/escape_lava_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

const FLOOR_STEP_Z := 7.0

var _sim: EscapeLavaSim
var _climber_nodes: Dictionary = {}
var _door_nodes: Dictionary = {}
var _door_mats: Dictionary = {}
var _lava_mesh: MeshInstance3D
var _camera: Camera3D

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.04, 0.02, 0.05), Color(1.0, 0.35, 0.12))

	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 6.8, 10.2)
	_camera.look_at_from_position(_camera.position, Vector3(0.0, 0.8, -1.5), Vector3.UP)
	add_child(_camera)

	# Rising Neon Lava
	_lava_mesh = MeshInstance3D.new()
	var lm := PlaneMesh.new()
	lm.size = Vector2(50.0, 70.0)
	_lava_mesh.mesh = lm
	_lava_mesh.position = Vector3(0.0, -2.8, -11.0)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.28, 0.06)
	lmat.emission_enabled = true
	lmat.emission = Color(1.0, 0.25, 0.05)
	lmat.emission_energy_multiplier = 2.0
	_lava_mesh.material_override = lmat
	add_child(_lava_mesh)

	# Build 4 glossy dark floors (terraced in -Z so upper floors never block the view) + 3 neon doors per floor
	var floor_mat := MinigameStageKit.create_glossy_floor_material(Color(0.22, 0.08, 0.06), Vector3(3.0, 2.0, 1.0))
	for f in range(EscapeLavaSim.FLOOR_COUNT):
		var fy := float(f) * EscapeLavaSim.FLOOR_HEIGHT
		var fz := -float(f) * FLOOR_STEP_Z
		var deck := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(EscapeLavaSim.ARENA_HALF_W * 2.0, 0.35, 6.4)
		deck.mesh = dm
		deck.position = Vector3(0.0, fy - 0.175, fz + 0.3)
		deck.material_override = floor_mat
		add_child(deck)
		MinigameStageKit.add_neon_border(self, Vector3(0.0, fy, fz + 0.3), Vector2(EscapeLavaSim.ARENA_HALF_W * 2.0, 6.4), Color(1.0, 0.45, 0.14))

		for d_idx in range(3):
			var door := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.3, 2.0, 0.25)
			door.mesh = bm
			door.position = Vector3(EscapeLavaSim.DOOR_XS[d_idx], fy + 1.0, fz + EscapeLavaSim.DOOR_Z)
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = Color(0.25, 0.65, 0.95)
			dmat.emission_enabled = true
			dmat.emission = Color(0.20, 0.60, 0.95)
			dmat.emission_energy_multiplier = 1.15
			door.material_override = dmat
			add_child(door)
			var key := "%d_%d" % [f, d_idx]
			_door_nodes[key] = door
			_door_mats[key] = dmat

func bind(sim: MinigameBase) -> void:
	_sim = sim as EscapeLavaSim
	_sim.door_tested.connect(_on_door_tested)
	for id in _sim.climbers:
		var c: EscapeLavaSim.Climber = _sim.climbers[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.48, col)
		av.rotation.y = PI
		MinigameAvatar.play_anim(av, "walk")
		var fy := float(c.floor_idx) * EscapeLavaSim.FLOOR_HEIGHT
		var fz := -float(c.floor_idx) * FLOOR_STEP_Z
		av.position = Vector3(c.pos.x, fy, fz + c.pos.y)
		add_child(av)
		_climber_nodes[id] = av

func _on_door_tested(floor_idx: int, door_idx: int, is_open: bool) -> void:
	var key := "%d_%d" % [floor_idx, door_idx]
	var dmat: StandardMaterial3D = _door_mats.get(key)
	if dmat:
		var col := Color(0.2, 0.95, 0.45) if is_open else Color(0.98, 0.18, 0.22)
		dmat.albedo_color = col
		dmat.emission = col
		dmat.emission_energy_multiplier = 2.0
	var dnode: MeshInstance3D = _door_nodes.get(key)
	if dnode and is_open:
		dnode.scale.y = 0.12
		dnode.position.y = float(floor_idx) * EscapeLavaSim.FLOOR_HEIGHT + 0.12

func _process(delta: float) -> void:
	if _sim == null:
		return
	if _lava_mesh:
		_lava_mesh.position.y = _sim.lava_y

	var focus_floor := 999
	var any_active := false
	for id in _sim.climbers:
		var c: EscapeLavaSim.Climber = _sim.climbers[id]
		var node: Node3D = _climber_nodes.get(id)
		var fy := float(c.floor_idx) * EscapeLavaSim.FLOOR_HEIGHT
		var fz := -float(c.floor_idx) * FLOOR_STEP_Z
		if c.alive and not c.escaped:
			focus_floor = mini(focus_floor, c.floor_idx)
			any_active = true
		if node:
			node.visible = c.alive and not c.escaped
			node.position = Vector3(c.pos.x, fy, fz + c.pos.y)

	var focus_y := float(focus_floor) * EscapeLavaSim.FLOOR_HEIGHT if any_active else maxf(0.0, _sim.lava_y + 1.5)
	var focus_z := -float(focus_floor) * FLOOR_STEP_Z if any_active else -focus_y * (FLOOR_STEP_Z / EscapeLavaSim.FLOOR_HEIGHT)

	if _camera:
		var target_cam := Vector3(0.0, focus_y + 6.8, focus_z + 10.2)
		_camera.position = _camera.position.lerp(target_cam, clampf(4.0 * delta, 0.0, 1.0))
		_camera.look_at(Vector3(0.0, focus_y + 0.8, focus_z - 1.5), Vector3.UP)
