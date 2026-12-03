class_name HarvestFood3D
extends Node3D
## 3D-Bühne für Harvest Food im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const HarvestFoodSim = preload("res://core/harvest_food_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: HarvestFoodSim
var _player_nodes: Dictionary = {}
var _carry_nodes: Dictionary = {}
var _item_nodes: Dictionary = {}
var _item_mat_std: StandardMaterial3D
var _item_mat_gold: StandardMaterial3D

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.03, 0.04, 0.08), Color(0.25, 0.95, 0.65))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 14.8, 12.8)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.0, 0.2), Vector3.UP)
	add_child(cam)

	var floor_m := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(HarvestFoodSim.ARENA_HALF_W * 2.0, 0.5, HarvestFoodSim.ARENA_HALF_D * 2.0)
	floor_m.mesh = fm
	floor_m.position = Vector3(0.0, -0.25, 0.0)
	floor_m.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.06, 0.20, 0.14), Vector3(4.0, 3.0, 1.0))
	add_child(floor_m)

	MinigameStageKit.add_neon_border(self, Vector3.ZERO, Vector2(HarvestFoodSim.ARENA_HALF_W * 2.0, HarvestFoodSim.ARENA_HALF_D * 2.0), Color(0.25, 0.95, 0.65))

	# Corner Goal Pads
	for i in range(4):
		var g := HarvestFoodSim.GOAL_POSITIONS[i]
		var pad := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.15
		cyl.bottom_radius = 1.25
		cyl.height = 0.06
		pad.mesh = cyl
		pad.position = Vector3(g.x, 0.03, g.y)
		var pmat := StandardMaterial3D.new()
		var col := PLAYER_COLORS[i]
		pmat.albedo_color = col
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 1.2
		pad.material_override = pmat
		add_child(pad)

	_item_mat_std = StandardMaterial3D.new()
	_item_mat_std.albedo_color = Color(0.25, 0.95, 0.85)
	_item_mat_std.emission_enabled = true
	_item_mat_std.emission = Color(0.2, 0.9, 0.8)
	_item_mat_std.emission_energy_multiplier = 1.5

	_item_mat_gold = StandardMaterial3D.new()
	_item_mat_gold.albedo_color = Color(1.0, 0.85, 0.2)
	_item_mat_gold.emission_enabled = true
	_item_mat_gold.emission = Color(1.0, 0.80, 0.15)
	_item_mat_gold.emission_energy_multiplier = 2.0

func bind(sim: MinigameBase) -> void:
	_sim = sim as HarvestFoodSim
	for id in _sim.harvesters:
		var h: HarvestFoodSim.Harvester = _sim.harvesters[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.48, col)
		MinigameAvatar.play_anim(av, "walk")
		av.position = Vector3(h.pos.x, 0.0, h.pos.y)
		add_child(av)
		_player_nodes[id] = av

		var carry := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.42, 0.42, 0.42)
		carry.mesh = cm
		carry.position = Vector3(0.0, 1.45, 0.0)
		carry.visible = false
		av.add_child(carry)
		_carry_nodes[id] = carry

func _process(delta: float) -> void:
	if _sim == null:
		return
	for id in _sim.harvesters:
		var h: HarvestFoodSim.Harvester = _sim.harvesters[id]
		var node: Node3D = _player_nodes.get(id)
		if node:
			node.position = Vector3(h.pos.x, 0.0, h.pos.y)
			if h.input_dir.length_squared() > 0.05:
				node.rotation.y = atan2(h.input_dir.x, h.input_dir.y)
		var carry: MeshInstance3D = _carry_nodes.get(id)
		if carry:
			carry.visible = (h.carrying_value > 0)
			if h.carrying_value > 0:
				carry.material_override = _item_mat_gold if h.carrying_value >= 3 else _item_mat_std
				carry.rotate_y(2.5 * delta)

	var active_items: Dictionary = {}
	for it in _sim.items:
		active_items[it.id] = true
		var inode: MeshInstance3D = _item_nodes.get(it.id)
		if inode == null:
			inode = MeshInstance3D.new()
			var bm := BoxMesh.new()
			var s := 0.52 if it.value >= 3 else 0.38
			bm.size = Vector3(s, s, s)
			inode.mesh = bm
			inode.material_override = _item_mat_gold if it.value >= 3 else _item_mat_std
			add_child(inode)
			_item_nodes[it.id] = inode
		inode.position = Vector3(it.pos.x, 0.35 + sin(Time.get_ticks_msec() * 0.005 + float(it.id)) * 0.08, it.pos.y)
		inode.rotate_y(2.2 * delta)

	for iid in _item_nodes.keys():
		if not active_items.has(iid):
			_item_nodes[iid].queue_free()
			_item_nodes.erase(iid)
