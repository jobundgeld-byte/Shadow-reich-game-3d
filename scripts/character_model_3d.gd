class_name CharacterModel3D
extends Node3D
## Realistischer Schatten-Krieger (semi-realistisch wie Genshin/Fortnite Mobile).
## 100% eigenes Design, prozedural aus geformten Primitiven + PBR-Materialien + eigenen Texturen.
## Blickrichtung: -Z (Godot-Konvention). Groesse ca. 1,85 m.
## Animationen prozedural: Idle (Atmen), Lauf (Arme schwingen, Beine, Cape), Angriff (Ausholen+Schlag), Hit (Zucken).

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

# Gelenke (Pivots)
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

# Animation
var anim_state := "idle"  # idle | run | attack | hit
var _phase := 0.0
var _attack_t := 0.0
var _hit_t := 0.0
var run_speed := 1.0

func _ready() -> void:
	_make_materials()
	_build()

func _make_materials() -> void:
	_mat_skin = _pbr("skin.png", 0.0, 0.58)
	_mat_skin.albedo_color = Color(0.90, 0.74, 0.62)
	_mat_face = _pbr("face.png", 0.0, 0.58)
	_mat_face.albedo_color = Color(0.94, 0.82, 0.72)
	_mat_hair = _pbr("hair.png", 0.05, 0.45)
	_mat_steel = _pbr("steel.png", 0.9, 0.32)
	_mat_dark_steel = _pbr("dark_steel.png", 0.85, 0.42)
	_mat_gold = _pbr("gold.png", 1.0, 0.28)
	_mat_leather = _pbr("leather.png", 0.0, 0.8)
	_mat_cloth = _pbr("cloth.png", 0.0, 0.9)
	_mat_cloth.albedo_color = Color(0.72, 0.66, 0.92)
	_mat_tabard = _pbr("tabard.png", 0.0, 0.85)
	_mat_tabard.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_blade = _pbr("steel.png", 0.85, 0.18)
	_mat_blade.albedo_color = Color(1.25, 1.27, 1.38)
	_mat_blade.emission_enabled = true
	_mat_blade.emission = Color(0.35, 0.38, 0.48)
	_mat_blade.emission_energy_multiplier = 0.35
	_mat_cape = _pbr("cape.png", 0.0, 0.88)
	_mat_cape.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_gem = StandardMaterial3D.new()
	_mat_gem.albedo_color = Color(0.42, 0.18, 0.85)
	_mat_gem.emission_enabled = true
	_mat_gem.emission = Color(0.5, 0.2, 1.0)
	_mat_gem.emission_energy_multiplier = 1.1
	_mat_gem.metallic = 0.2
	_mat_gem.roughness = 0.2

func _pbr(tex_name: String, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + tex_name)
	mat.metallic = metallic
	mat.roughness = roughness
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

# ---------- Bau-Helfer ----------
func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 32
	mesh.rings = 16
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _capsule(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 8
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _cylinder(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = 32
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _pivot(parent: Node3D, pos: Vector3, pname: String) -> Node3D:
	var node := Node3D.new()
	node.name = pname
	node.position = pos
	parent.add_child(node)
	return node

# ---------- Charakter bauen ----------
func _build() -> void:
	hips = _pivot(self, Vector3(0, 1.00, 0), "Hips")
	# Becken (Hose, dunkler Stoff)
	_sphere(hips, Vector3(0, 0.0, 0), 0.165, _mat_cloth, Vector3(1.05, 0.78, 0.82))
	# Guertel (Leder) + Goldschnalle
	_cylinder(hips, Vector3(0, 0.085, 0), 0.175, 0.185, 0.075, _mat_leather)
	_box(hips, Vector3(0, 0.085, -0.175), Vector3(0.09, 0.07, 0.025), _mat_gold)
	_box(hips, Vector3(0, 0.085, -0.19), Vector3(0.05, 0.04, 0.012), _mat_dark_steel)
	# Ruestungs-Schuerze (Faulds): 3 Stahlplatten vorne/seitlich
	for i in 3:
		var ang := deg_to_rad(-38.0 + i * 38.0)
		var px := sin(ang) * 0.19
		var pz := -cos(ang) * 0.155
		_box(hips, Vector3(px, -0.06, pz), Vector3(0.13, 0.14, 0.02), _mat_dark_steel, Vector3(10, rad_to_deg(-ang), 0))
	# Tabard vorne (violett, Halbmond-Emblem)
	var tabard := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.44)
	quad.material = _mat_tabard
	tabard.mesh = quad
	tabard.position = Vector3(0, -0.24, -0.168)
	tabard.rotation_degrees = Vector3(4, 180, 0)
	tabard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	hips.add_child(tabard)

	# ----- Oberkoerper -----
	torso = _pivot(hips, Vector3(0, 0.10, 0), "Torso")
	# Bauchplatte
	_cylinder(torso, Vector3(0, 0.07, 0), 0.165, 0.175, 0.16, _mat_dark_steel)
	# Brustpanzer (Hauptplatte)
	_sphere(torso, Vector3(0, 0.30, -0.01), 0.21, _mat_dark_steel, Vector3(1.18, 1.02, 0.74))
	# Brustmuskeln (zwei gewoelbte Platten)
	_sphere(torso, Vector3(-0.10, 0.365, -0.118), 0.10, _mat_dark_steel, Vector3(1.08, 0.78, 0.34))
	_sphere(torso, Vector3(0.10, 0.365, -0.118), 0.10, _mat_dark_steel, Vector3(1.08, 0.78, 0.34))
	# Mittelgrat + Goldleisten
	_box(torso, Vector3(0, 0.30, -0.175), Vector3(0.035, 0.30, 0.03), _mat_gold, Vector3(-6, 0, 0))
	_box(torso, Vector3(0, 0.475, -0.10), Vector3(0.32, 0.018, 0.07), _mat_gold, Vector3(-14, 0, 0))
	_box(torso, Vector3(0, 0.155, -0.15), Vector3(0.30, 0.025, 0.08), _mat_gold, Vector3(10, 0, 0))
	# Violetter Edelstein auf der Brust
	_sphere(torso, Vector3(0, 0.405, -0.172), 0.024, _mat_gem, Vector3(0.8, 1.15, 0.5))
	# Kragen
	_cylinder(torso, Vector3(0, 0.515, 0), 0.108, 0.155, 0.10, _mat_dark_steel)
	# Nieten (Gold, klein)
	for nx in [-0.16, 0.16]:
		for ny in [0.20, 0.42]:
			_sphere(torso, Vector3(nx, ny, -0.145), 0.012, _mat_gold)
	# Cape (dunkelviolett, faellt nach hinten +Z)
	_build_cape(torso)

	# ----- Kopf -----
	var neck := _cylinder(torso, Vector3(0, 0.545, 0), 0.055, 0.065, 0.09, _mat_skin)
	neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	head_pivot = _pivot(torso, Vector3(0, 0.60, 0), "Head")
	head_pivot.scale = Vector3.ONE * 1.07
	_build_head(head_pivot)

	# ----- Arme -----
	shoulder_l = _build_arm(torso, -1.0)
	shoulder_r = _build_arm(torso, 1.0)
	# Schwert in der rechten Hand
	_build_sword(hand_r)

	# ----- Beine -----
	hip_l = _build_leg(hips, -1.0)
	hip_r = _build_leg(hips, 1.0)

func _build_head(head: Node3D) -> void:
	# Schaedel mit gemaltem Gesicht (Augen, Brauen, Nase-Schattierung, Mund, Stoppeln, Narbe)
	_sphere(head, Vector3(0, 0.10, 0.005), 0.120, _mat_face, Vector3(0.92, 1.12, 0.98))
	# Kiefer + Kinn (Haut, gibt dem Gesicht Form im Profil)
	_sphere(head, Vector3(0, -0.018, 0.0), 0.066, _mat_skin, Vector3(0.84, 0.74, 0.84))
	# Nase (3D, fuer das Profil)
	_sphere(head, Vector3(0, 0.048, -0.108), 0.015, _mat_skin, Vector3(1.0, 1.3, 0.62))
	# Ohren (3D)
	for side in [-1.0, 1.0]:
		_sphere(head, Vector3(side * 0.102, 0.082, 0.002), 0.028, _mat_skin, Vector3(0.36, 0.82, 0.60))
	# Haare: Kappe + zurueckgekaemmte Fransen + Seiten + Ruecken
	_sphere(head, Vector3(0, 0.150, 0.034), 0.118, _mat_hair, Vector3(0.96, 0.98, 0.98))
	_sphere(head, Vector3(0, 0.195, -0.012), 0.100, _mat_hair, Vector3(0.96, 0.72, 0.92))
	for i in 7:
		var fx := -0.088 + i * 0.029
		var fl := 0.085 - absf(i - 3.0) * 0.011
		_box(head, Vector3(fx, 0.180, -0.092), Vector3(0.030, fl, 0.026), _mat_hair, Vector3(26, 0, 24.0 + (i - 3) * 4.0))
	for side in [-1.0, 1.0]:
		_box(head, Vector3(side * 0.102, 0.082, -0.018), Vector3(0.020, 0.11, 0.034), _mat_hair, Vector3(2, 0, side * 5.0))
	_sphere(head, Vector3(0, 0.045, 0.088), 0.105, _mat_hair, Vector3(0.88, 1.05, 0.52))

func _build_arm(torso_node: Node3D, side: float) -> Node3D:
	var shoulder := _pivot(torso_node, Vector3(side * 0.255, 0.455, 0), "Shoulder")
	# Schulterpanzer (Pauldron, 3 Schichten Stahl + Goldrand)
	_sphere(shoulder, Vector3(side * 0.028, 0.045, 0), 0.098, _mat_dark_steel, Vector3(1.0, 0.80, 1.02))
	_sphere(shoulder, Vector3(side * 0.042, 0.008, 0), 0.092, _mat_steel, Vector3(1.0, 0.66, 0.98))
	_sphere(shoulder, Vector3(side * 0.052, -0.030, 0), 0.084, _mat_dark_steel, Vector3(1.0, 0.58, 0.94))
	_cylinder(shoulder, Vector3(side * 0.03, 0.085, 0), 0.075, 0.095, 0.025, _mat_gold)
	# Oberarm (Muskel, Haut + Aermel oben)
	_capsule(shoulder, Vector3(side * 0.035, -0.14, 0), 0.070, 0.30, _mat_skin)
	_sphere(shoulder, Vector3(side * 0.040, -0.10, -0.018), 0.062, _mat_skin, Vector3(0.95, 1.25, 0.95))
	_cylinder(shoulder, Vector3(side * 0.032, -0.045, 0), 0.072, 0.068, 0.09, _mat_cloth)
	# Ellenbogen
	var elbow := _pivot(shoulder, Vector3(side * 0.04, -0.30, 0), "Elbow")
	_sphere(elbow, Vector3.ZERO, 0.052, _mat_skin)
	# Unterarm-Schiene (Stahl) + Goldbaender
	_cylinder(elbow, Vector3(0, -0.13, 0), 0.064, 0.052, 0.24, _mat_dark_steel)
	_cylinder(elbow, Vector3(0, -0.035, 0), 0.062, 0.060, 0.022, _mat_gold)
	_cylinder(elbow, Vector3(0, -0.225, 0), 0.052, 0.050, 0.022, _mat_gold)
	# Hand (Haut) + Daumen
	var hand := _pivot(elbow, Vector3(0, -0.29, 0), "Hand")
	_box(hand, Vector3(0, -0.045, 0), Vector3(0.055, 0.10, 0.065), _mat_skin)
	_sphere(hand, Vector3(side * -0.032, -0.03, -0.02), 0.020, _mat_skin, Vector3(0.7, 1.3, 0.7))
	if side > 0.0:
		hand_r = hand
		elbow_r = elbow
	else:
		elbow_l = elbow
	# Natuerliche Ruhehaltung: Arm leicht angewinkelt
	shoulder.rotation_degrees = Vector3(0, 0, side * 7.0)
	elbow.rotation_degrees = Vector3(-8, 0, 0)
	return shoulder

func _build_leg(hips_node: Node3D, side: float) -> Node3D:
	var hip := _pivot(hips_node, Vector3(side * 0.105, -0.04, 0), "Hip")
	# Oberschenkel (Muskel, dunkle Hose)
	_capsule(hip, Vector3(0, -0.22, 0), 0.088, 0.48, _mat_cloth)
	# Knie
	var knee := _pivot(hip, Vector3(0, -0.46, 0), "Knee")
	_sphere(knee, Vector3(0, 0, -0.045), 0.062, _mat_dark_steel, Vector3(0.95, 0.9, 0.7))
	# Schienbein-Schiene (Stahl) + Wade
	_capsule(knee, Vector3(0, -0.20, 0.012), 0.058, 0.42, _mat_cloth)
	_cylinder(knee, Vector3(0, -0.20, -0.018), 0.062, 0.050, 0.36, _mat_dark_steel)
	_cylinder(knee, Vector3(0, -0.045, -0.012), 0.068, 0.064, 0.024, _mat_gold)
	# Stiefel (Leder, Schaft + Fuss + Spitze + Sohle)
	_cylinder(knee, Vector3(0, -0.40, 0), 0.058, 0.052, 0.10, _mat_leather)
	_box(knee, Vector3(0, -0.470, -0.055), Vector3(0.105, 0.085, 0.27), _mat_leather)
	_box(knee, Vector3(0, -0.518, -0.058), Vector3(0.11, 0.028, 0.29), _mat_dark_steel)
	_sphere(knee, Vector3(0, -0.468, -0.178), 0.050, _mat_dark_steel, Vector3(1.02, 0.78, 1.05))
	if side > 0.0:
		knee_r = knee
	else:
		knee_l = knee
	return hip

func _build_sword(hand: Node3D) -> void:
	var sword := _pivot(hand, Vector3(0, -0.05, 0), "Sword")
	# Griff (Leder) + Goldringe + Knauf mit Edelstein
	_cylinder(sword, Vector3(0, 0.0, 0), 0.021, 0.023, 0.17, _mat_leather)
	_cylinder(sword, Vector3(0, 0.075, 0), 0.027, 0.027, 0.018, _mat_gold)
	_cylinder(sword, Vector3(0, -0.075, 0), 0.027, 0.027, 0.018, _mat_gold)
	_sphere(sword, Vector3(0, -0.115, 0), 0.034, _mat_gold)
	_sphere(sword, Vector3(0, -0.145, 0), 0.020, _mat_gem, Vector3(0.8, 1.1, 0.8))
	# Parierstange (gebogen, 3 Teile, Gold/Stahl)
	_box(sword, Vector3(0, 0.105, 0), Vector3(0.24, 0.028, 0.045), _mat_gold)
	_box(sword, Vector3(-0.135, 0.125, 0), Vector3(0.05, 0.024, 0.04), _mat_gold, Vector3(0, 0, 28))
	_box(sword, Vector3(0.135, 0.125, 0), Vector3(0.05, 0.024, 0.04), _mat_gold, Vector3(0, 0, -28))
	_sphere(sword, Vector3(0, 0.105, -0.028), 0.024, _mat_gem, Vector3(0.9, 0.9, 0.6))
	# Klinge (Metall, spitz) + Hohlkehle + violette Schneide
	_box(sword, Vector3(0, 0.62, 0), Vector3(0.052, 1.0, 0.012), _mat_blade)
	var tip := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.052, 0.16, 0.012)
	prism.material = _mat_blade
	tip.mesh = prism
	tip.position = Vector3(0, 1.20, 0)
	tip.rotation_degrees = Vector3(0, 0, 180)
	sword.add_child(tip)
	_box(sword, Vector3(0, 0.60, -0.009), Vector3(0.014, 0.92, 0.004), _mat_dark_steel)
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.65, 0.4, 1.0)
	edge_mat.emission_enabled = true
	edge_mat.emission = Color(0.55, 0.3, 1.0)
	edge_mat.emission_energy_multiplier = 0.9
	edge_mat.metallic = 0.6
	edge_mat.roughness = 0.3
	_box(sword, Vector3(-0.027, 0.62, 0), Vector3(0.004, 1.0, 0.013), edge_mat)
	_box(sword, Vector3(0.027, 0.62, 0), Vector3(0.004, 1.0, 0.013), edge_mat)
	# Ruhehaltung: Klinge zeigt nach unten-vorne (heldenhafte Idle-Pose)
	sword.rotation_degrees = Vector3(168, 0, 6)

func _build_cape(torso_node: Node3D) -> void:
	# Cape als gewelltes Gitter (ArrayMesh), dunkelviolett, Goldsaum unten
	var cols := 8
	var rows := 10
	var width_top := 0.40
	var width_bot := 0.56
	var length := 1.05
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for r in rows + 1:
		var t := float(r) / float(rows)
		var w := lerpf(width_top, width_bot, t)
		var y := -t * length
		var z := 0.16 + t * t * 0.30
		for c in cols + 1:
			var u := float(c) / float(cols)
			var x := (u - 0.5) * w
			var wave := sin(u * PI * 3.0) * 0.025 * t
			verts.append(Vector3(x, y, z + wave))
			uvs.append(Vector2(u, t))
			normals.append(Vector3(0, 0.25, 1).normalized())
	for r in rows:
		for c in cols:
			var a := r * (cols + 1) + c
			var b := a + 1
			var d := a + cols + 1
			var e := d + 1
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
	cape.position = Vector3(0, 0.50, 0.02)
	cape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	torso_node.add_child(cape)
	# Cape-Schliesse (Goldkette vorne)
	_sphere(torso_node, Vector3(-0.13, 0.50, -0.145), 0.019, _mat_gold)
	_sphere(torso_node, Vector3(0.13, 0.50, -0.145), 0.019, _mat_gold)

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
	hips.position = Vector3(0, 1.00, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	head_pivot.rotation = Vector3.ZERO
	shoulder_l.rotation_degrees = Vector3(0, 0, -7)
	shoulder_r.rotation_degrees = Vector3(0, 0, 7)
	elbow_l.rotation_degrees = Vector3(-8, 0, 0)
	elbow_r.rotation_degrees = Vector3(-8, 0, 0)
	hip_l.rotation = Vector3.ZERO
	hip_r.rotation = Vector3.ZERO
	knee_l.rotation = Vector3.ZERO
	knee_r.rotation = Vector3.ZERO
	cape.rotation = Vector3.ZERO

func _pose_idle(t: float) -> void:
	_reset_pose()
	var breath := sin(t * 1.8)
	torso.rotation.x = deg_to_rad(breath * 1.2)
	torso.position.y = 0.10 + breath * 0.004
	shoulder_l.rotation.x = deg_to_rad(sin(t * 1.8) * 2.5)
	shoulder_r.rotation.x = deg_to_rad(sin(t * 1.8 + 0.4) * 2.5)
	head_pivot.rotation.y = deg_to_rad(sin(t * 0.45) * 7.0)
	cape.rotation.x = deg_to_rad(sin(t * 1.3) * 1.5)

func _pose_run(p: float) -> void:
	_reset_pose()
	var s := sin(p)
	var c := cos(p)
	# Beine (gegenphasig), Knie beugen beim Vorschwingen
	hip_l.rotation.x = deg_to_rad(s * 52.0)
	hip_r.rotation.x = deg_to_rad(-s * 52.0)
	knee_l.rotation.x = deg_to_rad(maxf(0.0, -c) * 68.0 + 8.0)
	knee_r.rotation.x = deg_to_rad(maxf(0.0, c) * 68.0 + 8.0)
	# Arme schwingen gegenlaeufig, Ellenbogen angewinkelt
	shoulder_l.rotation.x = deg_to_rad(-s * 44.0)
	shoulder_r.rotation.x = deg_to_rad(s * 38.0)
	elbow_l.rotation.x = deg_to_rad(-58.0 + c * 14.0)
	elbow_r.rotation.x = deg_to_rad(-46.0 - c * 12.0)
	# Koerper: Vorlage, Drehung, Huepfen
	torso.rotation.x = deg_to_rad(-11.0)
	torso.rotation.y = deg_to_rad(s * 7.0)
	hips.position.y = 1.00 + absf(c) * 0.055
	hips.rotation.z = deg_to_rad(s * 3.0)
	head_pivot.rotation.x = deg_to_rad(7.0)
	# Cape fliegt nach hinten
	cape.rotation.x = deg_to_rad(34.0 + sin(p * 2.0) * 5.0)

func _pose_attack(t: float) -> void:
	_reset_pose()
	# Ausholen (0-0.35), Schlag (0.35-0.6), Erholen (0.6-1)
	var wind := smoothstep(0.0, 0.35, t)
	var slash := smoothstep(0.35, 0.6, t)
	var recover := smoothstep(0.6, 1.0, t)
	var raise := wind - slash * 1.6
	shoulder_r.rotation.x = deg_to_rad(-150.0 * raise + slash * 40.0 * (1.0 - recover))
	shoulder_r.rotation.z = deg_to_rad(7.0 + wind * 26.0 - slash * 20.0)
	elbow_r.rotation.x = deg_to_rad(-8.0 - wind * 52.0 + slash * 46.0)
	torso.rotation.y = deg_to_rad(wind * 24.0 - slash * 38.0 + recover * 14.0)
	torso.rotation.x = deg_to_rad(-wind * 6.0 + slash * 14.0 - recover * 8.0)
	hip_l.rotation.x = deg_to_rad(-slash * 16.0)
	hip_r.rotation.x = deg_to_rad(slash * 12.0)
	cape.rotation.x = deg_to_rad(slash * 16.0)

func _pose_hit(t: float) -> void:
	_reset_pose()
	var k := sin(t * PI)
	torso.rotation.x = deg_to_rad(k * 13.0)
	head_pivot.rotation.x = deg_to_rad(k * 16.0)
	shoulder_l.rotation.x = deg_to_rad(k * 22.0)
	shoulder_r.rotation.x = deg_to_rad(k * 18.0)
	hips.position.z = k * 0.05
