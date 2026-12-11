class_name ShadowCrystal3D
extends StaticBody3D
## 3D-Schatten-Kristall (wie Metin2: zerstörbarer Stein, eigene Designs).
## HP 50, Loot 5–10 Münzen + 25 EXP, Respawn nach 30 s.

signal smashed

var max_hp := 50
var hp := 50
var _respawn_timer := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("attackable")
	_rng.randomize()
	_build_body()

func _build_body() -> void:
	# Kristall: Oktaeder (violett, leuchtend)
	var mesh_inst := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 2.0, 1.2)
	mesh_inst.mesh = prism
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.3, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.2, 0.9)
	mat.emission_energy_multiplier = 0.8
	mesh_inst.material_override = mat
	mesh_inst.position = Vector3(0, 1.0, 0)
	add_child(mesh_inst)
	# Kollision
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 1.2)
	col.shape = shape
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

func _process(delta: float) -> void:
	if hp <= 0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			hp = max_hp
			visible = true
			set_physics_process(true)

func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		visible = false
		_respawn_timer = 30.0
		smashed.emit()
		var main = get_parent()
		if main and main.has_method("_crystal_smashed_3d"):
			main._crystal_smashed_3d(self)
