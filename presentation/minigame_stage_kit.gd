class_name MinigameStageKit
extends RefCounted
## Gemeinsamer Neon-Arcade-Bühnenbaukasten (spiegelnder dunkler Boden, SSR,
## UV/Synthwave-Licht, Glow/Bloom und prozeduraler Synthwave-Himmel).

static func setup_neon_environment(parent: Node3D, bg_color: Color = Color(0.03, 0.03, 0.08), accent: Color = Color(0.0, 0.92, 1.0)) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56, 42, 0)
	light.light_color = Color(0.88, 0.68, 1.0)
	light.light_energy = 1.6
	light.shadow_enabled = true
	parent.add_child(light)

	var rim := OmniLight3D.new()
	rim.position = Vector3(0.0, 5.5, -7.5)
	rim.light_color = accent
	rim.light_energy = 1.8
	rim.omni_range = 32.0
	parent.add_child(rim)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.02, 0.05)
	sky_mat.sky_horizon_color = Color(0.14, 0.06, 0.24)
	sky_mat.ground_bottom_color = bg_color
	sky_mat.ground_horizon_color = Color(0.08, 0.04, 0.16)
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.26, 0.48)
	e.ambient_light_energy = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.85
	e.glow_bloom = 0.35
	e.ssr_enabled = true
	e.ssr_max_steps = 32
	e.ssr_fade_in = 0.15
	e.ssr_fade_out = 2.0
	env.environment = e
	parent.add_child(env)

static func create_neon_grid_texture(base_col: Color = Color(0.035, 0.042, 0.072), line_col: Color = Color(0.07, 0.12, 0.20), size_px: int = 256, cells: int = 6) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.09
	var step := size_px / cells
	for y in range(size_px):
		for x in range(size_px):
			var n := noise.get_noise_2d(float(x), float(y)) * 0.014
			var c := Color(clampf(base_col.r + n, 0.0, 1.0), clampf(base_col.g + n, 0.0, 1.0), clampf(base_col.b + n, 0.0, 1.0))
			if (x % step) == 0 or (y % step) == 0:
				c = line_col
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func create_glossy_floor_material(accent_tint: Color = Color(0.08, 0.13, 0.22), uv_scale: Vector3 = Vector3(4.0, 4.0, 1.0)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = create_neon_grid_texture(Color(0.035, 0.042, 0.072), accent_tint)
	mat.uv1_scale = uv_scale
	mat.metallic = 0.72
	mat.roughness = 0.22
	mat.rim_enabled = true
	mat.rim = 0.35
	return mat

static func add_neon_border(parent: Node3D, center: Vector3, size_xz: Vector2, neon_col: Color, height_y: float = 0.06) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = neon_col
	mat.emission_enabled = true
	mat.emission = neon_col
	mat.emission_energy_multiplier = 2.0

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
