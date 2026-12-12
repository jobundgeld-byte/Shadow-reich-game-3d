class_name CharacterModel3D
extends Node3D
## Schatten-Krieger, organisch modelliert (keine Lego-Primitiven).
## Muskel-Proportionen wie ein MMORPG-Held, eigene Designs/Namen, PBR-Materialien.
## Blickrichtung -Z, Groesse ca. 1,88 m. Animationen prozedural: Idle/Lauf/Angriff/Hit.

const TEX := "res://assets/textures/"

var _mat_skin: StandardMaterial3D
var _mat_face: StandardMaterial3D
var _mat_hair: StandardMaterial3D
var _mat_steel: StandardMaterial3D
var _mat_dark_steel: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_leather: StandardMaterial3D
var _mat_cloth: StandardMaterial3D
var _mat_tabard: StandardMaterial3D
var _mat_blade: StandardMaterial3D
var _mat_cape: StandardMaterial3D
var _mat_gem: StandardMaterial3D

var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var hand_r: Node3D
var hip_l: Node3D
var hip_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var cape: MeshInstance3D

var anim_state := "idle"
var _phase := 0.0
var _attack_t := 0.0
var _hit_t := 0.0
var run_speed := 1.0

func _ready() -> void:
	_make_materials()
	_build()

func _make_materials() -> void:
	_mat_skin = _pbr("skin.png", 0.0, 0.58)
	_mat_skin.albedo_color = Color(0.92, 0.76, 0.64)
	_mat_face = _pbr("face.png", 0.0, 0.58)
	_mat_face.albedo_color = Color(0.96, 0.84, 0.74)
	_mat_face.texture_repeat = 1  # TEXTURE_REPEAT_ENABLED
	_mat_hair = _pbr("hair.png", 0.05, 0.42)
	_mat_hair.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_steel = _pbr("steel.png", 0.55, 0.34)
	_mat_steel.albedo_color = Color(1.12, 1.10, 1.04)
	_mat_steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_dark_steel = _pbr("dark_steel.png", 0.45, 0.40)
	_mat_dark_steel.albedo_color = Color(1.30, 1.26, 1.18)
	_mat_dark_steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_gold = _pbr("gold.png", 0.8, 0.30)
	_mat_gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_leather = _pbr("leather.png", 0.0, 0.78)
	_mat_cloth = _pbr("cloth.png", 0.0, 0.9)
	_mat_cloth.albedo_color = Color(0.74, 0.68, 0.94)
	_mat_tabard = _pbr("tabard.png", 0.0, 0.85)
	_mat_tabard.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_blade = _pbr("steel.png", 0.9, 0.16)
	_mat_blade.albedo_color = Color(1.28, 1.30, 1.42)
	_mat_blade.emission_enabled = true
	_mat_blade.emission = Color(0.36, 0.39, 0.50)
	_mat_blade.emission_energy_multiplier = 0.35
	_mat_cape = _pbr("cape.png", 0.0, 0.88)
	_mat_cape.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_gem = StandardMaterial3D.new()
	_mat_gem.albedo_color = Color(0.36, 0.14, 0.72)
	_mat_gem.emission_enabled = true
	_mat_gem.emission = Color(0.5, 0.2, 1.0)
	_mat_gem.emission_energy_multiplier = 0.75
	_mat_gem.metallic = 0.2
	_mat_gem.roughness = 0.2

func _pbr(tex_name: String, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + tex_name)
	mat.metallic = metallic
	mat.roughness = roughness
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

# ---------- Bau-Helfer (organische Meshes) ----------
func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _loft(parent: Node3D, profile: Array, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, segments: int = 22) -> MeshInstance3D:
	return _mesh(parent, MeshFactory3D.loft(profile, segments), mat, pos, rot_deg)

func _shell(parent: Node3D, profile: Array, arc_center: float, arc_width: float, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _mesh(parent, MeshFactory3D.shell(profile, arc_center, arc_width), mat, pos, rot_deg)

func _sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 28
	mesh.rings = 14
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _pivot(parent: Node3D, pos: Vector3, pname: String) -> Node3D:
	var node := Node3D.new()
	node.name = pname
	node.position = pos
	parent.add_child(node)
	return node

# Profil-Helfer: Punkte als [y, rx, rz]
func _prof(points: Array) -> Array:
	var out: Array = []
	for pt in points:
		out.append(Vector3(pt[0], pt[1], pt[2]))
	return out

# ---------- Charakter ----------
func _build() -> void:
	hips = _pivot(self, Vector3(0, 1.02, 0), "Hips")
	# Becken (Hose)
	_loft(hips, _prof([
		[-0.14, 0.145, 0.115], [-0.06, 0.175, 0.135], [0.03, 0.180, 0.140], [0.10, 0.165, 0.128],
	]), _mat_cloth)
	# Guertel + Schnalle
	_loft(hips, _prof([[0.055, 0.183, 0.143], [0.10, 0.186, 0.146], [0.145, 0.178, 0.138]]), _mat_leather)
	_sphere(hips, Vector3(0, 0.10, -0.148), 0.038, _mat_gold, Vector3(1.15, 0.85, 0.4))
	_sphere(hips, Vector3(0, 0.10, -0.160), 0.020, _mat_gem, Vector3(0.8, 1.1, 0.5))
	# Ruestungs-Rock (Platten rundum, wie ein Krieger-Rock, eigenes Design)
	for i in 7:
		var ang: float = deg_to_rad(-108.0 + i * 36.0)
		_shell(hips, _prof([
			[0.02, 0.190, 0.150], [-0.10, 0.205, 0.165], [-0.20, 0.220, 0.178], [-0.26, 0.228, 0.185],
		]), ang, deg_to_rad(33.0), _mat_dark_steel)
	# Tabard vorne
	var tabard := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.23, 0.46)
	quad.material = _mat_tabard
	tabard.mesh = quad
	tabard.position = Vector3(0, -0.22, -0.175)
	tabard.rotation_degrees = Vector3(5, 180, 0)
	tabard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	hips.add_child(tabard)

	# ----- Oberkoerper: Kuerass als organischer Loft (schmale Taille, breite Brust) -----
	torso = _pivot(hips, Vector3(0, 0.10, 0), "Torso")
	_loft(torso, _prof([
		[-0.04, 0.160, 0.122], [0.04, 0.168, 0.128], [0.14, 0.185, 0.138],
		[0.26, 0.225, 0.155], [0.36, 0.248, 0.162], [0.44, 0.235, 0.150],
		[0.50, 0.185, 0.125], [0.54, 0.120, 0.095],
	]), _mat_dark_steel)
	# Brustplatten (gebogene Schalen vorne)
	for side in [-1.0, 1.0]:
		_shell(torso, _prof([
			[0.24, 0.232, 0.162], [0.34, 0.255, 0.170], [0.43, 0.242, 0.158],
		]), side * 0.42, 0.78, _mat_steel)
	# Mittelgrat + Goldleisten (gebogene Schalen)
	_shell(torso, _prof([[0.10, 0.180, 0.140], [0.26, 0.233, 0.163], [0.42, 0.245, 0.160]]), 0.0, 0.22, _mat_gold)
	_shell(torso, _prof([[0.455, 0.228, 0.148], [0.485, 0.205, 0.135]]), 0.0, 2.4, _mat_gold)
	_shell(torso, _prof([[0.045, 0.176, 0.136], [0.075, 0.180, 0.139]]), 0.0, 2.6, _mat_gold)
	# Edelstein Brust
	_sphere(torso, Vector3(0, 0.40, -0.168), 0.026, _mat_gem, Vector3(0.8, 1.2, 0.55))
	# Kragen
	_loft(torso, _prof([[0.48, 0.150, 0.118], [0.54, 0.118, 0.098], [0.58, 0.105, 0.090]]), _mat_dark_steel)
	# Cape
	_build_cape(torso)
	# Hals (Muskel-Loft)
	_loft(torso, _prof([[0.50, 0.068, 0.062], [0.58, 0.058, 0.054], [0.64, 0.052, 0.050]]), _mat_skin)
	head_pivot = _pivot(torso, Vector3(0, 0.62, 0), "Head")
	_build_head(head_pivot)

	shoulder_l = _build_arm(torso, -1.0)
	shoulder_r = _build_arm(torso, 1.0)
	_build_sword(hand_r)
	hip_l = _build_leg(hips, -1.0)
	hip_r = _build_leg(hips, 1.0)

func _build_head(head: Node3D) -> void:
	# Geformter Schaedel mit gemaltem Gesicht (Kiefer, Wangenknochen, Nase integriert)
	_mesh(head, MeshFactory3D.head_mesh(0.108, 0.138, 0.116), _mat_face, Vector3(0, 0.10, 0.004))
	# Ohren
	for side in [-1.0, 1.0]:
		_sphere(head, Vector3(side * 0.104, 0.085, 0.004), 0.030, _mat_skin, Vector3(0.36, 0.85, 0.62))
	# Haare: Schale hinten + Seiten (Gesicht bleibt frei), Kuppel oben
	_shell(head, _prof([
		[0.01, 0.114, 0.120], [0.07, 0.121, 0.127], [0.14, 0.123, 0.129], [0.20, 0.110, 0.116],
	]), PI, 4.3, _mat_hair, Vector3(0, 0, 0.006))
	_loft(head, _prof([
		[0.155, 0.118, 0.124], [0.20, 0.108, 0.114], [0.24, 0.078, 0.084], [0.265, 0.032, 0.036],
	]), _mat_hair, Vector3(0, 0, 0.014), Vector3(-6, 0, 0))
	# Fransen: gebogene Schalen-Streifen, seitlich gekaemmt
	for i in 6:
		var fx: float = -0.078 + i * 0.031
		var fl: float = 0.085 - absf(i - 2.5) * 0.010
		_loft(head, _prof([
			[0.0, 0.017, 0.011], [-fl * 0.55, 0.015, 0.010], [-fl, 0.004, 0.003],
		]), _mat_hair, Vector3(fx, 0.215, -0.092), Vector3(16, 0, 20.0 + (i - 2) * 5.0), 10)
	# Seitenlocken (organisch, vor den Ohren)
	for side in [-1.0, 1.0]:
		_loft(head, _prof([
			[0.0, 0.020, 0.026], [-0.07, 0.017, 0.022], [-0.13, 0.006, 0.008],
		]), _mat_hair, Vector3(side * 0.100, 0.155, -0.030), Vector3(4, 0, side * 5.0), 12)
	# Rueckenhaare bis zum Nacken
	_loft(head, _prof([
		[0.02, 0.095, 0.045], [-0.06, 0.090, 0.042], [-0.13, 0.070, 0.034], [-0.17, 0.030, 0.016],
	]), _mat_hair, Vector3(0, 0.10, 0.095), Vector3(-8, 0, 0))

func _build_arm(torso_node: Node3D, side: float) -> Node3D:
	var shoulder := _pivot(torso_node, Vector3(side * 0.265, 0.455, 0), "Shoulder")
	# Schulterpanzer: 3 gebogene Platten + Finne (eigenes Design)
	for layer in 3:
		var r: float = 0.125 - layer * 0.016
		var y: float = 0.055 - layer * 0.045
		_loft(shoulder, _prof([
			[y - 0.055, r * 0.92, r * 0.95], [y, r, r * 1.02], [y + 0.045, r * 0.78, r * 0.82], [y + 0.070, r * 0.40, r * 0.44],
		]), _mat_dark_steel if layer % 2 == 0 else _mat_steel, Vector3(side * (0.02 + layer * 0.014), 0, 0))
	# Goldrand oben + Stachel-Finne
	_loft(shoulder, _prof([[0.085, 0.085, 0.088], [0.105, 0.070, 0.073]]), _mat_gold, Vector3(side * 0.02, 0, 0))
	_loft(shoulder, _prof([
		[0.0, 0.030, 0.012], [0.07, 0.022, 0.009], [0.13, 0.003, 0.002],
	]), _mat_steel, Vector3(side * 0.085, 0.06, 0), Vector3(0, 0, side * -24.0), 12)
	# Oberarm (Bizeps-Loft, Haut) + Aermel oben
	_loft(shoulder, _prof([
		[0.02, 0.062, 0.060], [-0.08, 0.082, 0.078], [-0.17, 0.078, 0.074],
		[-0.25, 0.060, 0.058], [-0.30, 0.050, 0.050],
	]), _mat_skin, Vector3(side * 0.035, 0, 0))
	_loft(shoulder, _prof([[0.03, 0.072, 0.070], [-0.03, 0.082, 0.079], [-0.07, 0.080, 0.077]]), _mat_cloth, Vector3(side * 0.033, 0, 0))
	# Ellenbogen + Unterarm (Muskel + Stahlschiene vorne)
	var elbow := _pivot(shoulder, Vector3(side * 0.04, -0.30, 0), "Elbow")
	_sphere(elbow, Vector3.ZERO, 0.052, _mat_skin, Vector3(1.0, 0.95, 1.0))
	_loft(elbow, _prof([
		[0.01, 0.056, 0.054], [-0.08, 0.064, 0.060], [-0.17, 0.054, 0.051], [-0.25, 0.042, 0.041],
	]), _mat_skin)
	_shell(elbow, _prof([
		[-0.01, 0.066, 0.064], [-0.10, 0.072, 0.068], [-0.20, 0.060, 0.057], [-0.26, 0.050, 0.048],
	]), 0.0, 2.5, _mat_dark_steel)
	_shell(elbow, _prof([[-0.02, 0.069, 0.067], [0.005, 0.066, 0.064]]), 0.0, 2.5, _mat_gold)
	_shell(elbow, _prof([[-0.255, 0.052, 0.050], [-0.23, 0.056, 0.053]]), 0.0, 2.5, _mat_gold)
	# Hand (geformt) + Daumen + Finger-Andeutung
	var hand := _pivot(elbow, Vector3(0, -0.28, 0), "Hand")
	_loft(hand, _prof([
		[0.01, 0.040, 0.046], [-0.05, 0.038, 0.044], [-0.10, 0.032, 0.038], [-0.13, 0.020, 0.026],
	]), _mat_skin)
	_loft(hand, _prof([[0.0, 0.016, 0.016], [-0.045, 0.014, 0.014], [-0.07, 0.007, 0.007]]),
		_mat_skin, Vector3(side * -0.034, -0.02, -0.022), Vector3(-14, 0, side * 18.0), 10)
	if side > 0.0:
		hand_r = hand
		elbow_r = elbow
	else:
		elbow_l = elbow
	shoulder.rotation_degrees = Vector3(0, 0, side * 6.0)
	elbow.rotation_degrees = Vector3(-8, 0, 0)
	return shoulder

func _build_leg(hips_node: Node3D, side: float) -> Node3D:
	var hip := _pivot(hips_node, Vector3(side * 0.108, -0.05, 0), "Hip")
	# Oberschenkel (Muskel-Loft, Hose)
	_loft(hip, _prof([
		[0.03, 0.088, 0.090], [-0.12, 0.098, 0.100], [-0.26, 0.086, 0.088],
		[-0.38, 0.068, 0.070], [-0.45, 0.058, 0.060],
	]), _mat_cloth)
	# Knie + Knieschutz
	var knee := _pivot(hip, Vector3(0, -0.46, 0), "Knee")
	_sphere(knee, Vector3(0, 0, -0.01), 0.060, _mat_cloth, Vector3(1.0, 0.95, 1.0))
	_shell(knee, _prof([[0.045, 0.066, 0.068], [0.0, 0.070, 0.072], [-0.045, 0.064, 0.066]]), 0.0, 1.7, _mat_dark_steel)
	# Wade (Muskel) + Schienbein-Schiene
	_loft(knee, _prof([
		[0.01, 0.058, 0.060], [-0.12, 0.068, 0.070], [-0.24, 0.054, 0.055],
		[-0.36, 0.042, 0.043], [-0.42, 0.038, 0.039],
	]), _mat_cloth)
	_shell(knee, _prof([
		[-0.01, 0.066, 0.068], [-0.14, 0.072, 0.074], [-0.28, 0.058, 0.059], [-0.40, 0.048, 0.049],
	]), 0.0, 2.2, _mat_dark_steel)
	_shell(knee, _prof([[-0.03, 0.069, 0.071], [-0.005, 0.067, 0.069]]), 0.0, 2.2, _mat_gold)
	# Stiefel (Schaft + Fuss geformt + Stahlkappe)
	_loft(knee, _prof([[-0.34, 0.056, 0.058], [-0.42, 0.052, 0.054], [-0.48, 0.050, 0.056]]), _mat_leather)
	_loft(knee, _prof([
		[0.0, 0.052, 0.058], [-0.035, 0.054, 0.070], [-0.055, 0.050, 0.082],
	]), _mat_leather, Vector3(0, -0.455, -0.035), Vector3(90, 0, 0))
	_sphere(knee, Vector3(0, -0.492, -0.175), 0.048, _mat_dark_steel, Vector3(1.02, 0.72, 1.1))
	if side > 0.0:
		knee_r = knee
	else:
		knee_l = knee
	return hip

func _build_sword(hand: Node3D) -> void:
	var sword := _pivot(hand, Vector3(0, -0.05, 0), "Sword")
	# Griff + Ringe + Knauf + Edelstein
	_loft(sword, _prof([[-0.085, 0.023, 0.023], [0.0, 0.025, 0.025], [0.085, 0.023, 0.023]]), _mat_leather, Vector3.ZERO, Vector3.ZERO, 14)
	_loft(sword, _prof([[0.068, 0.029, 0.029], [0.088, 0.029, 0.029]]), _mat_gold, Vector3.ZERO, Vector3.ZERO, 14)
	_loft(sword, _prof([[-0.088, 0.029, 0.029], [-0.068, 0.029, 0.029]]), _mat_gold, Vector3.ZERO, Vector3.ZERO, 14)
	_sphere(sword, Vector3(0, -0.115, 0), 0.034, _mat_gold)
	_sphere(sword, Vector3(0, -0.148, 0), 0.020, _mat_gem, Vector3(0.8, 1.15, 0.8))
	# Parierstange (gebogen: Mitte + hochgebogene Enden)
	_loft(sword, _prof([[0.0, 0.020, 0.028], [0.13, 0.016, 0.024], [0.20, 0.008, 0.014]]),
		_mat_gold, Vector3(0, 0.105, 0), Vector3(0, 0, -90), 12)
	_loft(sword, _prof([[0.0, 0.020, 0.028], [0.13, 0.016, 0.024], [0.20, 0.008, 0.014]]),
		_mat_gold, Vector3(0, 0.105, 0), Vector3(0, 0, 90), 12)
	_sphere(sword, Vector3(0, 0.105, -0.030), 0.024, _mat_gem, Vector3(0.9, 0.9, 0.6))
	# Klinge (Rauten-Querschnitt, spitz) + violette Schneiden
	_mesh(sword, MeshFactory3D.blade_mesh(1.12, 0.068, 0.020), _mat_blade, Vector3(0, 0.115, 0))
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.65, 0.4, 1.0)
	edge_mat.emission_enabled = true
	edge_mat.emission = Color(0.55, 0.3, 1.0)
	edge_mat.emission_energy_multiplier = 0.9
	edge_mat.metallic = 0.6
	edge_mat.roughness = 0.3
	_loft(sword, _prof([[0.0, 0.0035, 0.010], [0.85, 0.003, 0.008], [1.05, 0.001, 0.003]]),
		edge_mat, Vector3(-0.033, 0.13, 0), Vector3.ZERO, 8)
	_loft(sword, _prof([[0.0, 0.0035, 0.010], [0.85, 0.003, 0.008], [1.05, 0.001, 0.003]]),
		edge_mat, Vector3(0.033, 0.13, 0), Vector3.ZERO, 8)
	sword.rotation_degrees = Vector3(168, 0, 6)

func _build_cape(torso_node: Node3D) -> void:
	var cols := 10
	var rows := 12
	var width_top := 0.44
	var width_bot := 0.62
	var length := 1.08
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rows + 1:
		var t: float = float(r) / float(rows)
		var w: float = lerpf(width_top, width_bot, t)
		var y: float = -t * length
		var z: float = 0.15 + t * t * 0.32
		for c in cols + 1:
			var u: float = float(c) / float(cols)
			var x: float = (u - 0.5) * w
			var wave: float = sin(u * PI * 3.0) * 0.028 * t
			verts.append(Vector3(x, y, z + wave))
			uvs.append(Vector2(u, t))
			normals.append(Vector3(0, 0.25, 1).normalized())
	for r in rows:
		for c in cols:
			var a: int = r * (cols + 1) + c
			var b: int = a + 1
			var d: int = a + cols + 1
			var e: int = d + 1
			indices.append_array([a, d, b, b, d, e])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cape = MeshInstance3D.new()
	cape.mesh = mesh
	cape.material_override = _mat_cape
	cape.position = Vector3(0, 0.52, 0.02)
	cape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	torso_node.add_child(cape)
	_sphere(torso_node, Vector3(-0.14, 0.52, -0.145), 0.020, _mat_gold)
	_sphere(torso_node, Vector3(0.14, 0.52, -0.145), 0.020, _mat_gold)

# ---------- Animation ----------
func set_anim(state: String) -> void:
	anim_state = state
	if state == "attack":
		_attack_t = 0.0
	if state == "hit":
		_hit_t = 0.0

func _process(delta: float) -> void:
	_phase += delta
	match anim_state:
		"idle":
			_pose_idle(_phase)
		"run":
			_pose_run(_phase * 7.5 * run_speed)
		"attack":
			_attack_t += delta / 0.55
			_pose_attack(clampf(_attack_t, 0.0, 1.0))
			if _attack_t >= 1.0:
				anim_state = "idle"
		"hit":
			_hit_t += delta / 0.35
			_pose_hit(clampf(_hit_t, 0.0, 1.0))
			if _hit_t >= 1.0:
				anim_state = "idle"

func _reset_pose() -> void:
	hips.position = Vector3(0, 1.02, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	head_pivot.rotation = Vector3.ZERO
	shoulder_l.rotation_degrees = Vector3(0, 0, -6)
	shoulder_r.rotation_degrees = Vector3(0, 0, 6)
	elbow_l.rotation_degrees = Vector3(-8, 0, 0)
	elbow_r.rotation_degrees = Vector3(-8, 0, 0)
	hip_l.rotation = Vector3.ZERO
	hip_r.rotation = Vector3.ZERO
	knee_l.rotation = Vector3.ZERO
	knee_r.rotation = Vector3.ZERO
	cape.rotation = Vector3.ZERO

func _pose_idle(t: float) -> void:
	_reset_pose()
	var breath: float = sin(t * 1.8)
	torso.rotation.x = deg_to_rad(breath * 1.2)
	torso.position.y = 0.10 + breath * 0.004
	shoulder_l.rotation.x = deg_to_rad(sin(t * 1.8) * 2.5)
	shoulder_r.rotation.x = deg_to_rad(sin(t * 1.8 + 0.4) * 2.5)
	head_pivot.rotation.y = deg_to_rad(sin(t * 0.45) * 7.0)
	cape.rotation.x = deg_to_rad(sin(t * 1.3) * 1.5)

func _pose_run(p: float) -> void:
	_reset_pose()
	var s: float = sin(p)
	var c: float = cos(p)
	hip_l.rotation.x = deg_to_rad(s * 52.0)
	hip_r.rotation.x = deg_to_rad(-s * 52.0)
	knee_l.rotation.x = deg_to_rad(maxf(0.0, -c) * 68.0 + 8.0)
	knee_r.rotation.x = deg_to_rad(maxf(0.0, c) * 68.0 + 8.0)
	shoulder_l.rotation.x = deg_to_rad(-s * 44.0)
	shoulder_r.rotation.x = deg_to_rad(s * 38.0)
	elbow_l.rotation.x = deg_to_rad(-58.0 + c * 14.0)
	elbow_r.rotation.x = deg_to_rad(-46.0 - c * 12.0)
	torso.rotation.x = deg_to_rad(-11.0)
	torso.rotation.y = deg_to_rad(s * 7.0)
	hips.position.y = 1.02 + absf(c) * 0.055
	hips.rotation.z = deg_to_rad(s * 3.0)
	head_pivot.rotation.x = deg_to_rad(7.0)
	cape.rotation.x = deg_to_rad(34.0 + sin(p * 2.0) * 5.0)

func _pose_attack(t: float) -> void:
	_reset_pose()
	var wind: float = smoothstep(0.0, 0.35, t)
	var slash: float = smoothstep(0.35, 0.6, t)
	var recover: float = smoothstep(0.6, 1.0, t)
	var raise: float = wind - slash * 1.6
	shoulder_r.rotation.x = deg_to_rad(-150.0 * raise + slash * 40.0 * (1.0 - recover))
	shoulder_r.rotation.z = deg_to_rad(6.0 + wind * 26.0 - slash * 20.0)
	elbow_r.rotation.x = deg_to_rad(-8.0 - wind * 52.0 + slash * 46.0)
	torso.rotation.y = deg_to_rad(wind * 24.0 - slash * 38.0 + recover * 14.0)
	torso.rotation.x = deg_to_rad(-wind * 6.0 + slash * 14.0 - recover * 8.0)
	hip_l.rotation.x = deg_to_rad(-slash * 16.0)
	hip_r.rotation.x = deg_to_rad(slash * 12.0)
	cape.rotation.x = deg_to_rad(slash * 16.0)

func _pose_hit(t: float) -> void:
	_reset_pose()
	var k: float = sin(t * PI)
	torso.rotation.x = deg_to_rad(k * 13.0)
	head_pivot.rotation.x = deg_to_rad(k * 16.0)
	shoulder_l.rotation.x = deg_to_rad(k * 22.0)
	shoulder_r.rotation.x = deg_to_rad(k * 18.0)
	hips.position.z = k * 0.05
