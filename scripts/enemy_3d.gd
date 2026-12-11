class_name ShadowEnemy3D
extends CharacterBody3D
## 3D-Gegner (Schleim/Wolf, eigene Designs, keine kopierten Assets).
## Werte sind @export, damit Schleim und Wolf dieselbe Logik nutzen.

signal died

@export var speed := 2.0
@export var aggro_range := 8.0
@export var attack_range := 1.5
@export var attack_cooldown := 1.0
@export var max_hp := 30
@export var damage := 6
@export var exp_reward := 10
@export var coins_min := 1
@export var coins_max := 3
@export var is_wolf := false

@export var drop_shard_chance := 0.35
@export var drop_potion_chance := 0.20
@export var drop_ore_chance := 0.10
@export var drop_heart_chance := 0.0

var hp := 30
var _attack_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _target: Node3D = null

func _ready() -> void:
	add_to_group("attackable")
	_rng.randomize()
	hp = max_hp
	_build_body()

func _build_body() -> void:
	# Körper: Kugel (Schleim) oder Kapsel (Wolf)
	var body := MeshInstance3D.new()
	if is_wolf:
		var cap := CapsuleMesh.new()
		cap.radius = 0.5
		cap.height = 1.2
		body.mesh = cap
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.5, 0.6)
		body.material_override = mat
		body.position = Vector3(0, 0.6, 0)
	else:
		var sph := SphereMesh.new()
		sph.radius = 0.6
		sph.height = 1.2
		body.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.8, 0.4)
		body.material_override = mat
		body.position = Vector3(0, 0.6, 0)
	add_child(body)
	# Augen (2 kleine schwarze Kugeln)
	for eye_x in [-0.2, 0.2]:
		var eye := MeshInstance3D.new()
		var eye_sph := SphereMesh.new()
		eye_sph.radius = 0.08
		eye_sph.height = 0.16
		eye.mesh = eye_sph
		var eye_mat := StandardMaterial3D.new()
		eye_mat.albedo_color = Color(0, 0, 0)
		eye.material_override = eye_mat
		eye.position = Vector3(eye_x, 0.9, 0.5)
		add_child(eye)
	# Kollision
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.2
	col.shape = shape
	col.position = Vector3(0, 0.6, 0)
	add_child(col)

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	# Ziel suchen (Spieler in Aggro-Reichweite)
	var players: Array = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p: Node3D = players[0]
		var dist: float = global_position.distance_to(p.global_position)
		if dist < aggro_range:
			_target = p
		elif dist > aggro_range * 1.5:
			_target = null
	if _target and is_instance_valid(_target):
		var dir: Vector3 = _target.global_position - global_position
		dir.y = 0
		var dist: float = dir.length()
		if dist > attack_range:
			dir = dir.normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			rotation.y = atan2(-dir.x, -dir.z)
		else:
			velocity.x = 0
			velocity.z = 0
			if _attack_timer <= 0.0:
				_attack_timer = attack_cooldown
				if _target.has_method("take_damage"):
					_target.take_damage(damage)
	else:
		velocity.x = 0
		velocity.z = 0
	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = 0
	move_and_slide()

func take_damage(amount: int) -> void:
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()

func _die() -> void:
	# Drops (Zufall)
	var main = get_parent()
	if main and main.has_method("_enemy_died_3d"):
		main._enemy_died_3d(self)
	died.emit()
	queue_free()
