class_name CrazyCutter3D
extends Node3D
## 3D-Bühne für Crazy Cutter im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const CrazyCutterSim = preload("res://core/crazy_cutter_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: CrazyCutterSim
var _cutter_nodes: Dictionary = {}
var _trail_mats: Dictionary = {}

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.03, 0.03, 0.08), Color(0.25, 0.90, 1.0))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 14.5, 9.8)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.0, 0.2), Vector3.UP)
	add_child(cam)

	var pad_mat := MinigameStageKit.create_glossy_floor_material(Color(0.07, 0.10, 0.18), Vector3(2.0, 2.0, 1.0))
	for i in range(4):
		var cpos := CrazyCutterSim.PAD_CENTERS[i]
		var pad := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(CrazyCutterSim.PAD_HALF_W * 2.0, 0.4, CrazyCutterSim.PAD_HALF_D * 2.0)
		pad.mesh = bm
		pad.position = Vector3(cpos.x, -0.2, cpos.y)
		pad.material_override = pad_mat
		add_child(pad)
		MinigameStageKit.add_neon_border(self, Vector3(cpos.x, 0.0, cpos.y), Vector2(CrazyCutterSim.PAD_HALF_W * 2.0, CrazyCutterSim.PAD_HALF_D * 2.0), PLAYER_COLORS[i])

func bind(sim: MinigameBase) -> void:
	_sim = sim as CrazyCutterSim
	_sim.trail_added.connect(_on_trail_added)

	var guide_mat := StandardMaterial3D.new()
	guide_mat.albedo_color = Color(0.75, 0.85, 1.0)
	guide_mat.emission_enabled = true
	guide_mat.emission = Color(0.55, 0.80, 1.0)
	guide_mat.emission_energy_multiplier = 1.0

	for id in _sim.cutters:
		var c: CrazyCutterSim.Cutter = _sim.cutters[id]
		var center := CrazyCutterSim.PAD_CENTERS[(id - 1) % CrazyCutterSim.PAD_CENTERS.size()]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]

		# Render target contour dots on each pad
		for pt in _sim.contour:
			var dot := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.09
			sm.bottom_radius = 0.09
			sm.height = 0.04
			dot.mesh = sm
			dot.position = Vector3(center.x + pt.x, 0.02, center.y + pt.y)
			dot.material_override = guide_mat
			add_child(dot)

		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = col
		tmat.emission_enabled = true
		tmat.emission = col
		tmat.emission_energy_multiplier = 2.0
		_trail_mats[id] = tmat

		var av := MinigameAvatar.create_avatar(id, 0.36, col)
		MinigameAvatar.play_anim(av, "walk")
		av.position = Vector3(center.x + c.pos.x, 0.0, center.y + c.pos.y)
		add_child(av)
		_cutter_nodes[id] = av

func _on_trail_added(player_id: int, local_pos: Vector2) -> void:
	var center := CrazyCutterSim.PAD_CENTERS[(player_id - 1) % CrazyCutterSim.PAD_CENTERS.size()]
	var mark := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.14
	sm.bottom_radius = 0.14
	sm.height = 0.05
	mark.mesh = sm
	mark.position = Vector3(center.x + local_pos.x, 0.03, center.y + local_pos.y)
	mark.material_override = _trail_mats.get(player_id)
	add_child(mark)

func _process(_delta: float) -> void:
	if _sim == null:
		return
	for id in _sim.cutters:
		var c: CrazyCutterSim.Cutter = _sim.cutters[id]
		var center := CrazyCutterSim.PAD_CENTERS[(id - 1) % CrazyCutterSim.PAD_CENTERS.size()]
		var node: Node3D = _cutter_nodes.get(id)
		if node:
			node.position = Vector3(center.x + c.pos.x, 0.0, center.y + c.pos.y)
			if c.input_dir.length_squared() > 0.04:
				node.rotation.y = atan2(c.input_dir.x, c.input_dir.y)
