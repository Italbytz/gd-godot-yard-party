class_name HauntedDreams3D
extends Node3D
## 3D-Bühne für Haunted Dreams im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const HauntedDreamsSim = preload("res://core/haunted_dreams_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: HauntedDreamsSim
var _guardian_nodes: Dictionary = {}
var _ghost_nodes: Dictionary = {}
var _pulse_rings: Dictionary = {}
var _mat_normal: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _time_s: float = 0.0

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.04, 0.02, 0.08), Color(0.65, 0.25, 1.0))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 14.2, 12.2)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.2, 0.0), Vector3.UP)
	add_child(cam)

	var floor_m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = HauntedDreamsSim.ARENA_RADIUS
	cyl.bottom_radius = HauntedDreamsSim.ARENA_RADIUS * 0.96
	cyl.height = 0.6
	cyl.radial_segments = 64
	floor_m.mesh = cyl
	floor_m.position.y = -0.3
	floor_m.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.10, 0.06, 0.22), Vector3(4.0, 4.0, 1.0))
	add_child(floor_m)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = HauntedDreamsSim.ARENA_RADIUS - 0.18
	torus.outer_radius = HauntedDreamsSim.ARENA_RADIUS + 0.04
	torus.rings = 64
	ring.mesh = torus
	ring.position.y = 0.03
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.65, 0.30, 1.0)
	rmat.emission_enabled = true
	rmat.emission = Color(0.60, 0.25, 1.0)
	rmat.emission_energy_multiplier = 1.6
	ring.material_override = rmat
	add_child(ring)

	# Central Dream Core
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = HauntedDreamsSim.CORE_RADIUS
	cm.bottom_radius = HauntedDreamsSim.CORE_RADIUS * 1.08
	cm.height = 0.5
	core.mesh = cm
	core.position.y = 0.25
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.20, 0.85, 1.0)
	cmat.emission_enabled = true
	cmat.emission = Color(0.20, 0.85, 1.0)
	cmat.emission_energy_multiplier = 1.5
	core.material_override = cmat
	add_child(core)

	_mat_normal = StandardMaterial3D.new()
	_mat_normal.albedo_color = Color(0.75, 0.35, 1.0)
	_mat_normal.emission_enabled = true
	_mat_normal.emission = Color(0.70, 0.25, 1.0)
	_mat_normal.emission_energy_multiplier = 1.8

	_mat_gold = StandardMaterial3D.new()
	_mat_gold.albedo_color = Color(1.0, 0.85, 0.25)
	_mat_gold.emission_enabled = true
	_mat_gold.emission = Color(1.0, 0.80, 0.15)
	_mat_gold.emission_energy_multiplier = 2.2

func bind(sim: MinigameBase) -> void:
	_sim = sim as HauntedDreamsSim
	_sim.pulse_triggered.connect(_on_pulse_triggered)
	for id in _sim.guardians:
		var g: HauntedDreamsSim.Guardian = _sim.guardians[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.48, col)
		MinigameAvatar.play_anim(av, "walk")
		av.position = Vector3(g.pos.x, 0.0, g.pos.y)
		add_child(av)
		_guardian_nodes[id] = av

		var pring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = HauntedDreamsSim.PULSE_RADIUS - 0.12
		tm.outer_radius = HauntedDreamsSim.PULSE_RADIUS
		pring.mesh = tm
		pring.position.y = 0.08
		pring.visible = false
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = col
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 2.2
		pring.material_override = pmat
		av.add_child(pring)
		_pulse_rings[id] = {"node": pring, "timer": 0.0}

func _on_pulse_triggered(player_id: int) -> void:
	var entry: Dictionary = _pulse_rings.get(player_id, {})
	if not entry.is_empty():
		entry["timer"] = 0.22
		entry["node"].visible = true

func _process(delta: float) -> void:
	if _sim == null:
		return
	_time_s += delta

	for id in _sim.guardians:
		var g: HauntedDreamsSim.Guardian = _sim.guardians[id]
		var node: Node3D = _guardian_nodes.get(id)
		if node:
			node.position = Vector3(g.pos.x, 0.0, g.pos.y)
			if g.input_dir.length_squared() > 0.04:
				node.rotation.y = atan2(g.input_dir.x, g.input_dir.y)
		var p_entry: Dictionary = _pulse_rings.get(id, {})
		if not p_entry.is_empty() and p_entry["timer"] > 0.0:
			p_entry["timer"] -= delta
			if p_entry["timer"] <= 0.0:
				p_entry["node"].visible = false

	var active: Dictionary = {}
	for gh in _sim.ghosts:
		active[gh.id] = true
		var gnode: MeshInstance3D = _ghost_nodes.get(gh.id)
		if gnode == null:
			gnode = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.44 if gh.value >= 25 else 0.38
			sm.height = sm.radius * 2.3
			gnode.mesh = sm
			gnode.material_override = _mat_gold if gh.value >= 25 else _mat_normal
			add_child(gnode)
			_ghost_nodes[gh.id] = gnode
		gnode.position = Vector3(gh.pos.x, 0.65 + sin(_time_s * 4.0 + float(gh.id)) * 0.14, gh.pos.y)

	for gid in _ghost_nodes.keys():
		if not active.has(gid):
			_ghost_nodes[gid].queue_free()
			_ghost_nodes.erase(gid)
