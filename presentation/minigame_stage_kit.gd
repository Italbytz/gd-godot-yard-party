class_name MinigameStageKit
extends RefCounted
## Gemeinsamer Neon-Arcade-Bühnenbaukasten (Glow, Neon-Grid-Boden, Energie-Rahmen)
## für ein einheitliches, kontrastreiches Setting mit minimalem Aufwand.

static func setup_neon_environment(parent: Node3D, bg_color: Color = Color(0.03, 0.04, 0.09), accent: Color = Color(0.2, 0.85, 1.0)) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, 35, 0)
	light.light_color = Color(0.95, 0.97, 1.0)
	light.light_energy = 1.25
	light.shadow_enabled = true
	parent.add_child(light)

	var rim := OmniLight3D.new()
	rim.position = Vector3(0.0, 6.0, -8.0)
	rim.light_color = accent
	rim.light_energy = 1.6
	rim.omni_range = 28.0
	parent.add_child(rim)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg_color
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.22, 0.26, 0.38)
	e.glow_enabled = true
	e.glow_intensity = 0.65
	e.glow_bloom = 0.22
	env.environment = e
	parent.add_child(env)

static func create_neon_grid_texture(base_col: Color, line_col: Color, size_px: int = 256, cells: int = 8) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	img.fill(base_col)
	var step := size_px / cells
	for y in range(size_px):
		for x in range(size_px):
			var mx := x % step
			var my := y % step
			if mx < 3 or my < 3:
				img.set_pixel(x, y, line_col)
	return ImageTexture.create_from_image(img)

static func add_neon_border(parent: Node3D, center: Vector3, size_xz: Vector2, neon_col: Color, height_y: float = 0.06) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = neon_col
	mat.emission_enabled = true
	mat.emission = neon_col
	mat.emission_energy_multiplier = 1.8

	var hw := size_xz.x * 0.5
	var hd := size_xz.y * 0.5
	var rails := [
		[Vector3(0.0, height_y, -hd), Vector3(size_xz.x + 0.14, 0.10, 0.14)],
		[Vector3(0.0, height_y, hd), Vector3(size_xz.x + 0.14, 0.10, 0.14)],
		[Vector3(-hw, height_y, 0.0), Vector3(0.14, 0.10, size_xz.y)],
		[Vector3(hw, height_y, 0.0), Vector3(0.14, 0.10, size_xz.y)],
	]
	for r in rails:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = r[1]
		mi.mesh = bm
		mi.position = center + r[0]
		mi.material_override = mat
		parent.add_child(mi)
