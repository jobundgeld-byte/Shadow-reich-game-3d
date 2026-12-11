class_name ShadowPlayer3D
extends CharacterBody3D
## 3D-Spieler (wie Metin2: Third-Person, Kamera hinter dem Charakter, eigene Designs).
## Spiellogik (Level, Klassen, Skills, Ausrüstung, Boni) = gleiche Systeme wie in der 2D-Version.
## Nur Bewegung/Kampf/Physik sind 3D.

signal hp_changed(hp: int, max_hp: int)
signal exp_changed(exp: int, exp_needed: int)
signal level_changed(level: int)
signal coins_changed(coins: int)
signal inventory_changed(inventory: Dictionary)
signal died

const MAX_LEVEL := 100
const PVP_DAMAGE_MULT := 0.5
const SHIELD_REDUCTION := 0.6
const HASTE_SPEED_MULT := 1.6
const MOUNT_SPEED_MULT := 1.3

var level := 1
var exp := 0
var exp_needed := 100
var hp := 100
var max_hp := 100
var coins := 0
var total_coins_earned := 0
var total_damage_dealt := 0
var inventory := {"shard": 0, "potion": 0, "ore": 0, "heart": 0, "strong_potion": 0, "stone": 0, "shop_key": 0}
var class_id := ""
var attack_damage := 12
var attack_range := 2.5
var attack_cooldown := 0.45
var speed := 7.0
var skill_cooldown := 0.0
var equipment := {}
var has_mount := false

var _rng := RandomNumberGenerator.new()
var _attack_timer := 0.0
var _skill_timer := 0.0
var _skill2_timer := 0.0
var _heal_timer := 0.0
var _shield_timer := 0.0
var _haste_timer := 0.0
var _joystick_dir := Vector2.ZERO
var _auto_attack := false
var _mount_sprite: Node3D = null
var _camera_pivot: Node3D = null
var _camera: Camera3D = null

func _ready() -> void:
	add_to_group("player")
	_rng.randomize()
	_load_equipment()
	_load_mount()
	_apply_equipment_stats()
	_build_body()
	_build_camera()
	hp_changed.emit(hp, max_hp)
	exp_changed.emit(exp, exp_needed)
	coins_changed.emit(coins)

## 3D-Körper aus Primitiven (eigene Designs, keine kopierten Assets)
func _build_body() -> void:
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	body.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.35, 0.9)
	body.material_override = mat
	body.position = Vector3(0, 0.8, 0)
	add_child(body)
	# Kopf
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	head.mesh = sphere
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.95, 0.8, 0.65)
	head.material_override = head_mat
	head.position = Vector3(0, 1.9, 0)
	add_child(head)
	# Schwert (Box)
	var sword := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 1.2, 0.05)
	sword.mesh = box
	var sword_mat := StandardMaterial3D.new()
	sword_mat.albedo_color = Color(0.9, 0.85, 0.5)
	sword.material_override = sword_mat
	sword.position = Vector3(0.5, 1.0, 0)
	add_child(sword)
	# Kollision
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	col.shape = shape
	col.position = Vector3(0, 0.9, 0)
	add_child(col)

## Third-Person-Kamera (wie Metin2: hinter dem Charakter, leicht von oben)
func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0, 1.5, 0)
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 3.5, 6.0)
	_camera.rotation_degrees = Vector3(-20, 0, 0)
	_camera.fov = 60.0
	_camera.current = true
	_camera_pivot.add_child(_camera)

func _physics_process(delta: float) -> void:
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if _skill_timer > 0.0:
		_skill_timer -= delta
	if _skill2_timer > 0.0:
		_skill2_timer -= delta
	if _shield_timer > 0.0:
		_shield_timer -= delta
	if _haste_timer > 0.0:
		_haste_timer -= delta
	if _heal_timer > 0.0:
		_heal_timer -= delta
		heal(20.0 * delta)
	# Bewegung (WASD/Joystick, relativ zur Kamera)
	var input_dir := Vector2.ZERO
	input_dir.x = Input.get_axis("move_left", "move_right")
	input_dir.y = Input.get_axis("move_up", "move_down")
	if _joystick_dir.length() > 0.1:
		input_dir = _joystick_dir
	var move_speed: float = speed
	if has_mount:
		move_speed *= MOUNT_SPEED_MULT
	if _haste_timer > 0.0:
		move_speed *= HASTE_SPEED_MULT
	# Kamera-Richtung (Y-Achse)
	var cam_basis: Basis = _camera.global_transform.basis
	var forward: Vector3 = -cam_basis.z
	forward.y = 0
	forward = forward.normalized()
	var right: Vector3 = cam_basis.x
	right.y = 0
	right = right.normalized()
	var move_vec: Vector3 = (right * input_dir.x) + (forward * -input_dir.y)
	if move_vec.length() > 1.0:
		move_vec = move_vec.normalized()
	velocity.x = move_vec.x * move_speed
	velocity.z = move_vec.z * move_speed
	velocity.y -= 20.0 * delta
	if is_on_floor():
		velocity.y = 0
	move_and_slide()
	# Blickrichtung zum Laufziel
	if move_vec.length() > 0.1:
		var target_yaw: float = atan2(-move_vec.x, -move_vec.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)
	# Auto-Angriff
	if _auto_attack and _attack_timer <= 0.0:
		try_attack()

func set_joystick_dir(dir: Vector2) -> void:
	_joystick_dir = dir

func set_auto_attack(enabled: bool) -> void:
	_auto_attack = enabled

## Angriff (Nahkampf, Reichweite je nach Klasse)
func try_attack() -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	var main = get_parent()
	if main and main.has_method("_player_attack_3d"):
		main._player_attack_3d(self)

## Schaden nehmen (mit Schild-Reduktion, Duell-Abwehr)
func take_damage(amount: int, from_player: bool = false) -> void:
	var dmg: float = float(amount)
	if _shield_timer > 0.0:
		dmg *= (1.0 - SHIELD_REDUCTION)
	if from_player:
		var def: int = Bonuses.total(get_all_bonuses(), "duel_def")
		dmg *= (1.0 - float(def) / 100.0)
	hp -= int(dmg)
	if hp <= 0:
		hp = 0
		_die()
	hp_changed.emit(hp, max_hp)

func heal(amount: float) -> void:
	hp = mini(int(hp + amount), max_hp)
	hp_changed.emit(hp, max_hp)

func _die() -> void:
	died.emit()
	hp = max_hp
	position = Vector3(0, 0, 0)
	hp_changed.emit(hp, max_hp)

## EXP + Level-Up (bis Level 100)
func gain_exp(amount: int) -> void:
	var exp_bonus: int = Bonuses.total(get_all_bonuses(), "exp")
	amount = int(round(float(amount) * (1.0 + float(exp_bonus) / 100.0)))
	exp += amount
	while exp >= exp_needed and level < MAX_LEVEL:
		exp -= exp_needed
		level += 1
		exp_needed = 100 + (level - 1) * 50
		max_hp += 15
		hp = max_hp
		attack_damage += 3
		level_changed.emit(level)
		hp_changed.emit(hp, max_hp)
	exp_changed.emit(exp, exp_needed)

func add_coins(amount: int) -> void:
	if amount > 0:
		var coin_bonus: int = Bonuses.total(get_all_bonuses(), "coins")
		amount = int(round(float(amount) * (1.0 + float(coin_bonus) / 100.0)))
		total_coins_earned += amount
	coins += amount
	coins_changed.emit(coins)

func add_item(item_id: String, amount: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	inventory_changed.emit(inventory)

func use_potion() -> bool:
	if int(inventory.get("strong_potion", 0)) > 0:
		inventory["strong_potion"] = int(inventory["strong_potion"]) - 1
		heal(60)
		inventory_changed.emit(inventory)
		return true
	if int(inventory.get("potion", 0)) > 0:
		inventory["potion"] = int(inventory["potion"]) - 1
		heal(30)
		inventory_changed.emit(inventory)
		return true
	return false

## Klasse wählen (Stats + Skills)
func set_class(p_class_id: String) -> void:
	class_id = p_class_id
	var def: Dictionary = GameClasses.get_def(p_class_id)
	max_hp = int(def["max_hp"])
	hp = max_hp
	attack_damage = int(def["damage"])
	attack_range = float(def["attack_range"]) / 40.0
	attack_cooldown = float(def["attack_cooldown"])
	speed = float(def["speed"]) / 30.0
	skill_cooldown = 0.0
	_skill_timer = 0.0
	_skill2_timer = 0.0
	_heal_timer = 0.0
	GameClasses.save_class_id(p_class_id)
	_apply_equipment_stats()
	hp = max_hp
	hp_changed.emit(hp, max_hp)

## Skill 1 (Klassen-Skill)
func use_skill() -> bool:
	if _skill_timer > 0.0 or class_id.is_empty():
		return false
	var def: Dictionary = GameClasses.get_def(class_id)
	_skill_timer = float(def["skill_cooldown"])
	match class_id:
		"krieger":
			_shield_timer = 5.0
		"klinge":
			_haste_timer = 4.0
		"magier":
			var main = get_parent()
			if main and main.has_method("_magier_skill_3d"):
				main._magier_skill_3d(self)
		"heiler":
			heal(30 + level * 5 + max_hp / 4)
	return true

## Skill 2 (Spezial-Attacke, ab Level 5)
func use_skill2() -> bool:
	if _skill2_timer > 0.0 or class_id.is_empty() or level < 5:
		return false
	var def: Dictionary = GameClasses.get_def(class_id)
	_skill2_timer = float(def["skill2_cooldown"])
	var main = get_parent()
	if main and main.has_method("_special_skill_3d"):
		main._special_skill_3d(self)
	return true

## Ausrüstung (Slots: Waffe, Rüstung, Amulett, Helm, Stiefel, Schild, Ring, Kette)
func get_all_bonuses() -> Array:
	var all: Array = []
	for slot in equipment.keys():
		var item: Dictionary = equipment[slot]
		for b in item.get("bonuses", []):
			all.append(b)
	return all

func equip(slot: String, item: Dictionary) -> void:
	equipment[slot] = item
	_apply_equipment_stats()
	_save_equipment()

func _apply_equipment_stats() -> void:
	var bonus_hp: int = Bonuses.total(get_all_bonuses(), "max_hp")
	var base_max: int = int(GameClasses.get_def(class_id)["max_hp"]) + (level - 1) * 15 if not class_id.is_empty() else 100 + (level - 1) * 15
	var armor_hp: int = 0
	if equipment.has("armor"):
		armor_hp = int(equipment["armor"].get("hp", 0))
		armor_hp += int(equipment["armor"].get("upgrade", 0)) * 5
	max_hp = base_max + bonus_hp + armor_hp
	hp = mini(hp, max_hp)
	var base_dmg: int = int(GameClasses.get_def(class_id)["damage"]) + (level - 1) * 3 if not class_id.is_empty() else 12 + (level - 1) * 3
	var weapon_dmg: int = 0
	if equipment.has("weapon"):
		weapon_dmg = int(equipment["weapon"].get("dmg", 0))
		weapon_dmg += int(equipment["weapon"].get("upgrade", 0)) * 2
	attack_damage = base_dmg + weapon_dmg
	hp_changed.emit(hp, max_hp)

func _save_equipment() -> void:
	var file := FileAccess.open("user://equipment.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(equipment))
		file.close()

func _load_equipment() -> void:
	if not FileAccess.file_exists("user://equipment.json"):
		equipment = {"weapon": {"name": "Schatten-Schwert", "bonuses": [Bonuses.random_bonus(_rng, false)]}}
		_save_equipment()
		return
	var file := FileAccess.open("user://equipment.json", FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		equipment = parsed

func reroll_bonus(slot: String, index: int) -> bool:
	if not equipment.has(slot):
		return false
	var item: Dictionary = equipment[slot]
	var bonuses: Array = item.get("bonuses", [])
	if index < 0 or index >= bonuses.size():
		return false
	var is_pvp: bool = slot == "amulet"
	bonuses[index] = Bonuses.random_bonus(_rng, is_pvp)
	item["bonuses"] = bonuses
	equipment[slot] = item
	_apply_equipment_stats()
	_save_equipment()
	return true

## Mount (Schatten-Wolf, +30% Tempo)
func set_mount(enabled: bool) -> void:
	has_mount = enabled
	var file := FileAccess.open("user://mount.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"has_mount": enabled}))
		file.close()

func _load_mount() -> void:
	if not FileAccess.file_exists("user://mount.json"):
		return
	var file := FileAccess.open("user://mount.json", FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		has_mount = bool(parsed.get("has_mount", false))
