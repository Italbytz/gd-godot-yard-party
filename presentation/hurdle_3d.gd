class_name Hurdle3D
extends Node3D
## 3D-Bühne für Hurdle (SuperTuxParty-inspiriert).

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const HurdleSim = preload("res://core/hurdle_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: HurdleSim
var _runner_nodes: Dictionary = {}
var _hurdle_nodes: Dictionary = {}
var _stripes: Array[MeshInstance3D] = []
var _hurdle_mat: StandardMaterial3D

func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 35, 0)
	light.light_energy = 1.25
	light.shadow_enabled = true
	add_child(light)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.12, 0.20)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.52, 0.65)
	env.environment = e
	add_child(env)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 9.2, 12.2)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.5, -1.5), Vector3.UP)
	add_child(cam)

	# Track deck
	var deck := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(HurdleSim.TRACK_HALF_W * 2.0 + 0.8, 0.5, 28.0)
	deck.mesh = dbox
	deck.position = Vector3(0.0, -0.25, -4.5)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.24, 0.28, 0.36)
	dmat.roughness = 0.78
	deck.material_override = dmat
	add_child(deck)

	# Scrolling speed stripes
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.85, 0.88, 0.94, 0.35)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(10):
		var st := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(HurdleSim.TRACK_HALF_W * 1.9, 0.02, 0.35)
		st.mesh = sb
		st.position = Vector3(0.0, 0.02, -16.0 + float(i) * 2.6)
		st.material_override = smat
		add_child(st)
		_stripes.append(st)

	_hurdle_mat = StandardMaterial3D.new()
	_hurdle_mat.albedo_color = Color(0.95, 0.26, 0.22)
	_hurdle_mat.emission_enabled = true
	_hurdle_mat.emission = Color(0.85, 0.20, 0.15)
	_hurdle_mat.emission_energy_multiplier = 0.45

func bind(sim: MinigameBase) -> void:
	_sim = sim as HurdleSim
	for id in _sim.runners:
		var r: HurdleSim.Runner = _sim.runners[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.52, col)
		av.rotation.y = PI
		MinigameAvatar.play_anim(av, "walk")
		av.position = Vector3(r.pos.x, r.y, r.pos.y)
		add_child(av)
		_runner_nodes[id] = av

func _process(delta: float) -> void:
	if _sim == null:
		return

	# Scroll stripes
	for st in _stripes:
		st.position.z += _sim.scroll_speed * delta
		if st.position.z > 8.5:
			st.position.z -= 26.0

	# Sync runners
	for id in _sim.runners:
		var r: HurdleSim.Runner = _sim.runners[id]
		var node: Node3D = _runner_nodes.get(id)
		if node:
			node.visible = r.alive
			node.position = Vector3(r.pos.x, r.y, r.pos.y)

	# Sync hurdles
	var active_ids: Dictionary = {}
	for h in _sim.hurdles:
		active_ids[h.id] = true
		var hnode: MeshInstance3D = _hurdle_nodes.get(h.id)
		if hnode == null:
			hnode = MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(h.half_w * 2.0, h.height, 0.45)
			hnode.mesh = bm
			hnode.material_override = _hurdle_mat
			add_child(hnode)
			_hurdle_nodes[h.id] = hnode
		hnode.position = Vector3(h.x_center, h.height * 0.5, h.z)

	for hid in _hurdle_nodes.keys():
		if not active_ids.has(hid):
			_hurdle_nodes[hid].queue_free()
			_hurdle_nodes.erase(hid)
