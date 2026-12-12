extends SceneTree
## Laedt ein GLB-Modell (KI-generiert) und macht Screenshots vorne/hinten/seite.
## Aufruf: godot --path . --script res://scripts/glb_showcase.gd -- <pfad_zur_glb>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var glb_path: String = args[0] if args.size() > 0 else "res://assets/models/krieger.glb"
	var packed: PackedScene = load(glb_path)
	if packed == null:
		print("GLB FEHLER: konnte nicht laden: ", glb_path)
		quit(1)
		return
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.48, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_bottom_color = Color(0.25, 0.35, 0.25)
	sky_mat.ground_horizon_color = Color(0.75, 0.85, 0.95)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.95, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 25, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.75, 0.82, 1.0)
	world.add_child(fill)
	# Gras-Boden + Steinscheibe
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_texture = load("res://assets/textures/grass.png")
	grass_mat.uv1_scale = Vector3(24, 24, 1)
	grass_mat.roughness = 0.95
	plane.material = grass_mat
	ground.mesh = plane
	world.add_child(ground)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.25
	cyl.height = 0.09
	cyl.radial_segments = 40
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.62, 0.64, 0.68)
	stone_mat.roughness = 0.9
	cyl.material = stone_mat
	disc.mesh = cyl
	disc.position = Vector3(0, 0.045, 0)
	world.add_child(disc)
	# Modell laden + auf 1,88 m skalieren, Fuesse auf Scheibe
	var model: Node3D = packed.instantiate()
	world.add_child(model)
	await process_frame
	var aabb := _scene_aabb(model)
	print("GLB AABB: pos=", aabb.position, " size=", aabb.size)
	var height: float = aabb.size.y
	if height > 0.01:
		var s: float = 1.88 / height
		model.scale = Vector3.ONE * s
		model.position = Vector3(-(aabb.position.x + aabb.size.x * 0.5) * s, 0.09 - aabb.position.y * s, -(aabb.position.z + aabb.size.z * 0.5) * s)
	var cam := Camera3D.new()
	cam.fov = 42.0
	world.add_child(cam)
	cam.current = true
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	var shots := {
		"ki_krieger_vorne.png": Vector3(0.35, 1.35, -3.1),
		"ki_krieger_hinten.png": Vector3(-0.5, 1.5, 3.3),
		"ki_krieger_seite.png": Vector3(3.1, 1.3, -0.4),
	}
	for fname in shots:
		cam.position = shots[fname]
		cam.look_at(Vector3(0, 0.98, 0), Vector3.UP)
		await process_frame
		await process_frame
		var img: Image = root.get_texture().get_image()
		var err: int = img.save_png("res://screenshots/" + fname)
		print("SHOT ", fname, " err=", err)
	print("GLB SHOWCASE DONE")
	quit(0)

func _scene_aabb(node: Node) -> AABB:
	var result := AABB()
	var first := true
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var box: AABB = mi.global_transform * mi.get_aabb()
			if first:
				result = box
				first = false
			else:
				result = result.merge(box)
		for child in n.get_children():
			stack.append(child)
	return result
