class_name MinigameAvatar
extends RefCounted
## Gemeinsamer 3D-Avatar-Baukasten auf Basis von Kenney character-a..d.glb.

const CHAR_SCENES := [
	preload("res://assets/kenney_3d/character-a.glb"),
	preload("res://assets/kenney_3d/character-b.glb"),
	preload("res://assets/kenney_3d/character-c.glb"),
	preload("res://assets/kenney_3d/character-d.glb"),
]

static func create_avatar(player_id: int, radius: float, color: Color) -> Node3D:
	var node := Node3D.new()

	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 1.1
	cyl.bottom_radius = radius * 1.15
	cyl.height = 0.08
	ring.mesh = cyl
	ring.position.y = 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.4
	ring.material_override = mat
	node.add_child(ring)

	var char_scene: PackedScene = CHAR_SCENES[(player_id - 1) % CHAR_SCENES.size()]
	var cnode := char_scene.instantiate() as Node3D
	if cnode:
		cnode.name = "Char"
		var sc := radius * 1.45
		cnode.scale = Vector3(sc, sc, sc)
		var anim := cnode.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim:
			for an in ["idle", "walk"]:
				if anim.has_animation(an):
					anim.get_animation(an).loop_mode = Animation.LOOP_LINEAR
			if anim.has_animation("idle"):
				anim.play("idle")
		node.add_child(cnode)

	return node

static func play_anim(avatar_or_char: Node3D, anim_name: String) -> void:
	if avatar_or_char == null:
		return
	var cnode := avatar_or_char.get_node_or_null("Char") as Node3D
	if cnode == null:
		cnode = avatar_or_char
	var anim := cnode.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null:
		return
	if anim.has_animation(anim_name):
		if anim.current_animation != anim_name:
			anim.play(anim_name)
	elif anim_name == "idle":
		for fallback in ["idle", "walk"]:
			if anim.has_animation(fallback):
				anim.play(fallback)
				break
