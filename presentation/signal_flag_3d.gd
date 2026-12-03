class_name SignalFlag3D
extends Node3D
## 3D-Bühne für Signal Flag im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const SignalFlagSim = preload("res://core/signal_flag_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: SignalFlagSim
var _avatar_nodes: Dictionary = {}
var _signal_mat: StandardMaterial3D

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.03, 0.03, 0.08), Color(1.0, 0.80, 0.20))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 6.2, 10.5)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.8, 0.0), Vector3.UP)
	add_child(cam)

	var floor_m := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(14.0, 0.5, 9.0)
	floor_m.mesh = fm
	floor_m.position = Vector3(0.0, -0.25, 0.0)
	floor_m.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.20, 0.16, 0.06), Vector3(4.0, 2.5, 1.0))
	add_child(floor_m)

	MinigameStageKit.add_neon_border(self, Vector3.ZERO, Vector2(14.0, 9.0), Color(1.0, 0.80, 0.20))

	var beacon := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.9
	bm.bottom_radius = 1.1
	bm.height = 1.6
	beacon.mesh = bm
	beacon.position = Vector3(0.0, 1.8, -2.8)
	_signal_mat = StandardMaterial3D.new()
	_signal_mat.albedo_color = Color(0.25, 0.55, 0.95)
	_signal_mat.emission_enabled = true
	_signal_mat.emission = Color(0.25, 0.55, 0.95)
	_signal_mat.emission_energy_multiplier = 0.8
	beacon.material_override = _signal_mat
	add_child(beacon)

func bind(sim: MinigameBase) -> void:
	_sim = sim as SignalFlagSim
	for id in _sim.reactors:
		var x := -3.6 + float(id - 1) * 2.4
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.52, col)
		av.position = Vector3(x, 0.0, 1.4)
		av.rotation.y = PI
		add_child(av)
		_avatar_nodes[id] = av

func _process(_delta: float) -> void:
	if _sim == null:
		return
	if _signal_mat:
		if _sim.phase == SignalFlagSim.Phase.ACTIVE:
			var col := Color(1.0, 0.18, 0.22) if _sim.is_bluff else Color(0.2, 0.95, 0.45)
			_signal_mat.albedo_color = col
			_signal_mat.emission = col
			_signal_mat.emission_energy_multiplier = 2.0
		else:
			_signal_mat.albedo_color = Color(0.25, 0.45, 0.85)
			_signal_mat.emission = Color(0.25, 0.45, 0.85)
			_signal_mat.emission_energy_multiplier = 0.4
	for id in _sim.reactors:
		var r: SignalFlagSim.Reactor = _sim.reactors[id]
		var node: Node3D = _avatar_nodes.get(id)
		if node:
			node.visible = r.alive
