class_name LaserLeap3D
extends Node3D
## 3D-Bühne für Laser Leap im Neon-Arcade-Stil.

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const MinigameStageKit = preload("res://presentation/minigame_stage_kit.gd")
const LaserLeapSim = preload("res://core/laser_leap_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: LaserLeapSim
var _jumper_nodes: Dictionary = {}
var _beam_pivot: Node3D

func _ready() -> void:
	MinigameStageKit.setup_neon_environment(self, Color(0.03, 0.02, 0.07), Color(1.0, 0.18, 0.55))

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 10.8, 11.8)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.4, 0.0), Vector3.UP)
	add_child(cam)

	var platform := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = LaserLeapSim.ARENA_RADIUS
	cyl.bottom_radius = LaserLeapSim.ARENA_RADIUS * 0.95
	cyl.height = 0.8
	cyl.radial_segments = 64
	platform.mesh = cyl
	platform.position.y = -0.4
	platform.material_override = MinigameStageKit.create_glossy_floor_material(Color(0.22, 0.06, 0.18), Vector3(4.0, 4.0, 1.0))
	add_child(platform)

	# Neon outer ring
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = LaserLeapSim.ARENA_RADIUS - 0.18
	torus.outer_radius = LaserLeapSim.ARENA_RADIUS + 0.04
	torus.rings = 64
	ring.mesh = torus
	ring.position.y = 0.03
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.2, 0.9, 1.0)
	rmat.emission_enabled = true
	rmat.emission = Color(0.2, 0.9, 1.0)
	rmat.emission_energy_multiplier = 1.6
	ring.material_override = rmat
	add_child(ring)

	# Central emitter hub + sweeping neon laser beam
	var hub := MeshInstance3D.new()
	var hcyl := CylinderMesh.new()
	hcyl.top_radius = 0.45
	hcyl.bottom_radius = 0.55
	hcyl.height = 0.85
	hub.mesh = hcyl
	hub.position.y = 0.425
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.15, 0.16, 0.22)
	hmat.metallic = 0.8
	hmat.roughness = 0.2
	hub.material_override = hmat
	add_child(hub)

	_beam_pivot = Node3D.new()
	_beam_pivot.position.y = 0.45
	add_child(_beam_pivot)

	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.12
	bm.bottom_radius = 0.12
	bm.height = LaserLeapSim.BEAM_RADIUS
	beam.mesh = bm
	beam.rotation.z = PI * 0.5
	beam.position.x = LaserLeapSim.BEAM_RADIUS * 0.5
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.18, 0.45)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.15, 0.45)
	bmat.emission_energy_multiplier = 2.6
	beam.material_override = bmat
	_beam_pivot.add_child(beam)

func bind(sim: MinigameBase) -> void:
	_sim = sim as LaserLeapSim
	for id in _sim.jumpers:
		var j: LaserLeapSim.Jumper = _sim.jumpers[id]
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.5, col)
		add_child(av)
		av.look_at_from_position(Vector3(j.pos.x, j.y, j.pos.y), Vector3.ZERO, Vector3.UP)
		_jumper_nodes[id] = av

func _process(_delta: float) -> void:
	if _sim == null:
		return
	if _beam_pivot:
		_beam_pivot.rotation.y = -_sim.beam_angle
	for id in _sim.jumpers:
		var j: LaserLeapSim.Jumper = _sim.jumpers[id]
		var node: Node3D = _jumper_nodes.get(id)
		if node:
			node.visible = j.alive
			node.position = Vector3(j.pos.x, maxf(0.0, j.y), j.pos.y)
