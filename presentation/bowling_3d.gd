class_name Bowling3D
extends Node3D
## 3D-Bühne für Bowling 1v3 im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const BowlingSim = preload("res://core/bowling_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: BowlingSim
var _player_nodes: Dictionary = {}
var _ball_nodes: Dictionary = {}
var _ball_mat: StandardMaterial3D

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.03, 0.03, 0.08), Color(0.2, 0.9, 1.0))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 9.5, 11.8)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.3, -0.5), Vector3.UP)
	add_child(cam)

	var lane := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(BowlingSim.LANE_HALF_W * 2.0 + 0.6, 0.5, 15.0)
	lane.mesh = lm
	lane.position = Vector3(0.0, -0.25, 0.5)
	lane.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.08, 0.16, 0.26), Vector3(3.0, 5.0, 1.0))
	add_child(lane)

	MinigameStageKit.add_neon_border(self, Vector3(0.0, 0.0, 0.5), Vector2(BowlingSim.LANE_HALF_W * 2.0 + 0.6, 15.0), Color(0.15, 0.90, 1.0))

	_ball_mat = StandardMaterial3D.new()
	_ball_mat.albedo_color = Color(1.0, 0.25, 0.55)
	_ball_mat.emission_enabled = true
	_ball_mat.emission = Color(1.0, 0.20, 0.55)
	_ball_mat.emission_energy_multiplier = 1.9
	_ball_mat.metallic = 0.4
	_ball_mat.roughness = 0.15

func bind(sim: MinigameBase) -> void:
	_sim = sim as BowlingSim
	for id in _sim.participants:
		var p: BowlingSim.Participant = _sim.participants[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.52, col)
		av.rotation.y = PI if p.is_bowler else 0.0
		av.position = Vector3(p.pos.x, p.y, p.pos.y)
		add_child(av)
		_player_nodes[id] = av

func _process(delta: float) -> void:
	if _sim == null:
		return
	for id in _sim.participants:
		var p: BowlingSim.Participant = _sim.participants[id]
		var node: Node3D = _player_nodes.get(id)
		if node:
			node.visible = p.alive
			node.rotation.y = PI if p.is_bowler else 0.0
			node.position = Vector3(p.pos.x, maxf(0.0, p.y), p.pos.y)

	var active_balls: Dictionary = {}
	for b in _sim.balls:
		active_balls[b.id] = true
		var bnode: MeshInstance3D = _ball_nodes.get(b.id)
		if bnode == null:
			bnode = MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = b.radius
			sm.height = b.radius * 2.0
			bnode.mesh = sm
			bnode.material_override = _ball_mat
			add_child(bnode)
			_ball_nodes[b.id] = bnode
		bnode.position = Vector3(b.pos.x, b.radius, b.pos.y)
		bnode.rotate_x(-BowlingSim.BALL_SPEED * delta / maxf(0.1, b.radius))

	for bid in _ball_nodes.keys():
		if not active_balls.has(bid):
			_ball_nodes[bid].queue_free()
			_ball_nodes.erase(bid)
