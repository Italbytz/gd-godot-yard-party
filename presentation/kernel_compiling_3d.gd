class_name KernelCompiling3D
extends Node3D
## 3D-Bühne für Kernel Compiling (SuperTuxParty-inspiriert).

const MinigameAvatar = preload("res://presentation/minigame_avatar.gd")
const KernelCompilingSim = preload("res://core/kernel_compiling_sim.gd")

const PLAYER_COLORS: Array[Color] = [
	Color("ef5350"),
	Color("42a5f5"),
	Color("ffee58"),
	Color("66bb6a")
]

var _sim: KernelCompilingSim
var _avatar_nodes: Dictionary = {}
var _screen_mats: Dictionary = {}
var _beacon_mat: StandardMaterial3D

func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	light.light_energy = 1.2
	light.shadow_enabled = true
	add_child(light)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.08, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.42, 0.55)
	e.glow_enabled = true
	e.glow_intensity = 0.5
	env.environment = e
	add_child(env)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 6.2, 10.5)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.8, 0.0), Vector3.UP)
	add_child(cam)

	var floor_m := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(16.0, 0.5, 10.0)
	floor_m.mesh = fm
	floor_m.position = Vector3(0.0, -0.25, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.14, 0.18, 0.25)
	floor_m.material_override = fmat
	add_child(floor_m)

	# Central prompt beacon
	var beacon := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.6, 1.4, 0.4)
	beacon.mesh = bm
	beacon.position = Vector3(0.0, 2.2, -3.2)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(0.15, 0.20, 0.30)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(0.2, 0.5, 1.0)
	_beacon_mat.emission_energy_multiplier = 0.6
	beacon.material_override = _beacon_mat
	add_child(beacon)

func bind(sim: MinigameBase) -> void:
	_sim = sim as KernelCompilingSim
	for id in _sim.coders:
		var x := -3.75 + float(id - 1) * 2.5
		var col: Color = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
		var av := MinigameAvatar.create_avatar(id, 0.55, col)
		av.position = Vector3(x, 0.0, 1.2)
		av.rotation.y = PI
		add_child(av)
		_avatar_nodes[id] = av

		# Coding console in front of each player
		var desk := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(1.5, 0.85, 0.8)
		desk.mesh = dm
		desk.position = Vector3(x, 0.425, -0.4)
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(0.20, 0.24, 0.32)
		desk.material_override = dmat
		add_child(desk)

		var screen := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.2, 0.75, 0.15)
		screen.mesh = sm
		screen.position = Vector3(x, 1.2, -0.5)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = col
		smat.emission_enabled = true
		smat.emission = col
		smat.emission_energy_multiplier = 0.4
		screen.material_override = smat
		add_child(screen)
		_screen_mats[id] = smat

func _process(_delta: float) -> void:
	if _sim == null:
		return
	if _beacon_mat:
		if _sim.phase == KernelCompilingSim.Phase.ACTIVE:
			_beacon_mat.emission = Color(0.2, 0.9, 0.5)
			_beacon_mat.emission_energy_multiplier = 1.4
		else:
			_beacon_mat.emission = Color(0.2, 0.4, 0.8)
			_beacon_mat.emission_energy_multiplier = 0.35

	for id in _sim.coders:
		var c: KernelCompilingSim.Coder = _sim.coders[id]
		var smat: StandardMaterial3D = _screen_mats.get(id)
		if smat:
			if c.lockout_s > 0.0:
				smat.emission = Color(0.95, 0.2, 0.2)
				smat.emission_energy_multiplier = 1.5
			elif c.solved_this_round:
				smat.emission = Color(0.2, 0.95, 0.45)
				smat.emission_energy_multiplier = 1.4
			else:
				smat.emission = PLAYER_COLORS[(id - 1) % PLAYER_COLORS.size()]
				smat.emission_energy_multiplier = 0.4
