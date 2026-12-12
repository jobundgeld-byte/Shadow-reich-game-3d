extends SceneTree
## Showcase: realistischer Schatten-Krieger, 3 Screenshots (vorne / hinten / Laufen).
## Echtes Rendering via Xvfb + Mesa. Speichert PNGs in screenshots/.

const MODEL_SCRIPT := preload("res://scripts/character_model_3d.gd")
const OUT := "/home/hatch/workspace/shadow-reich-game-3d/screenshots/"

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_build_environment(world)
	_build_ground(world)
	_build_clouds(world)

	var model: CharacterModel3D = MODEL_SCRIPT.new()
	world.add_child(model)
	await process_frame
	await process_frame
	model.set_process(false)

	var camera := Camera3D.new()
	camera.fov = 42.0
	camera.current = true
	world.add_child(camera)

	# 1) VON VORNE (Idle, heldenhafte Pose)
	model._pose_idle(0.6)
	camera.position = Vector3(0.30, 1.40, -2.95)
	camera.look_at(Vector3(0, 0.98, 0), Vector3.UP)
	await _shot("krieger_vorne.png")

	# 2) VON HINTEN (Cape + Rueckenpanzer)
	model._pose_idle(0.6)
	camera.position = Vector3(-0.50, 1.52, 3.15)
	camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	await _shot("krieger_hinten.png")

	# 3) BEIM LAUFEN (Mitte des Schritts, Cape fliegt)
	model._pose_run(1.15)
	camera.position = Vector3(2.45, 1.22, -2.30)
	camera.look_at(Vector3(0, 0.95, 0), Vector3.UP)
	await _shot("krieger_laufen.png")

	print("SHOWCASE DONE")
	quit(0)

func _shot(file_name: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(OUT + file_name)
	print("SHOT ", file_name, " err=", err)

func _build_environment(world: Node3D) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.42, 0.82)
	sky_mat.sky_horizon_color = Color(0.62, 0.76, 0.92)
	sky_mat.ground_bottom_color = Color(0.30, 0.36, 0.26)
	sky_mat.ground_horizon_color = Color(0.74, 0.84, 0.96)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.08
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = false
	env.glow_intensity = 0.35
	env.glow_strength = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	# Sonne (warm, von oben rechts, weiche Schatten)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 40.0
	world.add_child(sun)
	# Fuell-Licht (kuehl, von links, ohne Schatten)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 55, 0)
	fill.light_color = Color(0.75, 0.82, 1.0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	world.add_child(fill)

func _build_ground(world: Node3D) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/grass.png")
	mat.uv1_scale = Vector3(18, 18, 18)
	mat.roughness = 0.95
	mat.albedo_color = Color(0.58, 0.70, 0.52)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.material_override = mat
	world.add_child(ground)
	# Stein-Kreis unter dem Charakter (Praesentation)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.25
	cyl.height = 0.06
	cyl.radial_segments = 48
	disc.mesh = cyl
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.34, 0.33, 0.32)
	disc_mat.roughness = 0.9
	disc.material_override = disc_mat
	disc.position = Vector3(0, 0.03, 0)
	world.add_child(disc)

func _build_clouds(world: Node3D) -> void:
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(1, 1, 1, 0.92)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.roughness = 1.0
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var cloud := Node3D.new()
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(38.0, 60.0)
		cloud.position = Vector3(cos(ang) * dist, rng.randf_range(13.0, 20.0), sin(ang) * dist)
		for j in 5:
			var puff := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = rng.randf_range(1.6, 3.2)
			sph.height = sph.radius * 2.0
			sph.radial_segments = 20
			sph.rings = 10
			puff.mesh = sph
			puff.material_override = cloud_mat
			puff.position = Vector3(rng.randf_range(-3.2, 3.2), rng.randf_range(-0.5, 0.7), rng.randf_range(-1.2, 1.2))
			puff.scale = Vector3(1.25, 0.55, 1.0)
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.add_child(puff)
		world.add_child(cloud)
