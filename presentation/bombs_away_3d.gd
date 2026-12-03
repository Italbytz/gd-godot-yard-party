class_name BombsAway3D
extends Node3D
## 3D-Bühne für Bombs Away im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const BombsAwaySim = preload("res://core/bombs_away_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: BombsAwaySim
var _island_pivot: Node3D
var _player_nodes: Dictionary = {}
var _bomb_nodes: Dictionary = {}
var _target_mat_std: StandardMaterial3D
var _target_mat_mega: StandardMaterial3D
var _ball_mat: StandardMaterial3D

func _init() -> void:
	_island_pivot = Node3D.new()
	add_child(_island_pivot)

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.02, 0.05, 0.10), Color(0.20, 0.75, 1.0))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 10.5, 11.2)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.2, 0.0), Vector3.UP)
	add_child(cam)

	# Ocean surface
	var sea := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(50.0, 50.0)
	sea.mesh = sm
	sea.position.y = -1.6
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.03, 0.18, 0.32)
	smat.emission_enabled = true
	smat.emission = Color(0.04, 0.25, 0.45)
	smat.emission_energy_multiplier = 0.65
	sea.material_override = smat
	add_child(sea)

	# Tilting Island Pivot (created in _init so bind() works before _ready())

	var deck := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = BombsAwaySim.ISLAND_RADIUS
	cyl.bottom_radius = BombsAwaySim.ISLAND_RADIUS * 0.90
	cyl.height = 0.8
	cyl.radial_segments = 48
	deck.mesh = cyl
	deck.position.y = -0.4
	deck.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.22, 0.16, 0.08), Vector3(3.0, 3.0, 1.0))
	_island_pivot.add_child(deck)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = BombsAwaySim.ISLAND_RADIUS - 0.18
	torus.outer_radius = BombsAwaySim.ISLAND_RADIUS + 0.05
	torus.rings = 48
	ring.mesh = torus
	ring.position.y = 0.03
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.72, 0.22)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.68, 0.18)
	rmat.emission_energy_multiplier = 1.5
	ring.material_override = rmat
	_island_pivot.add_child(ring)

	_target_mat_std = StandardMaterial3D.new()
	_target_mat_std.albedo_color = Color(1.0, 0.25, 0.20)
	_target_mat_std.emission_enabled = true
	_target_mat_std.emission = Color(1.0, 0.20, 0.15)
	_target_mat_std.emission_energy_multiplier = 2.0

	_target_mat_mega = StandardMaterial3D.new()
	_target_mat_mega.albedo_color = Color(1.0, 0.60, 0.10)
	_target_mat_mega.emission_enabled = true
	_target_mat_mega.emission = Color(1.0, 0.55, 0.08)
	_target_mat_mega.emission_energy_multiplier = 2.4

	_ball_mat = StandardMaterial3D.new()
	_ball_mat.albedo_color = Color(0.15, 0.15, 0.20)
	_ball_mat.metallic = 0.8
	_ball_mat.roughness = 0.25

func bind(sim: MinigameBase) -> void:
	_sim = sim as BombsAwaySim
	for id in _sim.islanders:
		var p: BombsAwaySim.Islander = _sim.islanders[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.46, col)
		MinigameAvatar.play_anim(av, "walk")
		av.position = Vector3(p.pos.x, 0.0, p.pos.y)
		_island_pivot.add_child(av)
		_player_nodes[id] = av

func _process(_delta: float) -> void:
	if _sim == null:
		return

	_island_pivot.rotation.z = -_sim.tilt.x
	_island_pivot.rotation.x = _sim.tilt.y

	for id in _sim.islanders:
		var p: BombsAwaySim.Islander = _sim.islanders[id]
		var node: Node3D = _player_nodes.get(id)
		if node:
			node.visible = p.alive
			node.position = Vector3(p.pos.x, 0.0, p.pos.y)
			if p.input_dir.length_squared() > 0.04:
				node.rotation.y = atan2(p.input_dir.x, p.input_dir.y)

	var active: Dictionary = {}
	for b in _sim.bombs:
		active[b.id] = true
		var entry: Dictionary = _bomb_nodes.get(b.id, {})
		if entry.is_empty():
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = b.radius - 0.12
			tm.outer_radius = b.radius
			ring.mesh = tm
			ring.position = Vector3(b.target.x, 0.04, b.target.y)
			ring.material_override = _target_mat_mega if b.is_mega else _target_mat_std
			_island_pivot.add_child(ring)

			var ball := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.55 if b.is_mega else 0.36
			sm.height = sm.radius * 2.0
			ball.mesh = sm
			ball.material_override = _ball_mat
			add_child(ball)
			entry = {"ring": ring, "ball": ball}
			_bomb_nodes[b.id] = entry

		var t := clampf(1.0 - b.fuse_s / maxf(0.1, b.max_fuse_s), 0.0, 1.0)
		var ring_node: MeshInstance3D = entry["ring"]
		ring_node.scale = Vector3.ONE * lerpf(0.35, 1.0, t)
		var ball_node: MeshInstance3D = entry["ball"]
		var start_pos := Vector3(b.target.x * 0.4, 7.5, -14.0)
		var end_pos := Vector3(b.target.x, 0.3, b.target.y)
		var pos := start_pos.lerp(end_pos, t)
		pos.y += sin(t * PI) * 4.0
		ball_node.position = pos

	for bid in _bomb_nodes.keys():
		if not active.has(bid):
			_bomb_nodes[bid]["ring"].queue_free()
			_bomb_nodes[bid]["ball"].queue_free()
			_bomb_nodes.erase(bid)
