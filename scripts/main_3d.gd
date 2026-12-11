extends Node3D
## Shadow-Reich 3D — Haupt-Szene (wie Metin2: 3D-Dorf, Third-Person-Kamera, eigene Designs).
## Spiellogik (Quests, Erfolge, Gilden, Klassen, Boni, Admin, Werkbank, Item-Shop) = gleiche Systeme wie 2D.
## Welt, Bewegung, Kampf, Kamera = 3D.

const PLAYER_SCRIPT := preload("res://scripts/player_3d.gd")
const ENEMY_SCRIPT := preload("res://scripts/enemy_3d.gd")
const CRYSTAL_SCRIPT := preload("res://scripts/crystal_3d.gd")

const MAP_SIZE := Vector2(60, 60)
const CRYSTAL_POS := Vector3(10, 0, -10)

var player: ShadowPlayer3D
var _enemies: Array = []
var _crystal: ShadowCrystal3D
var _rng := RandomNumberGenerator.new()

# Systeme (gleiche wie 2D)
var _quests: Quests
var _achievements: Achievements
var _ideas: Ideas
var _chat: ShadowChat
var _guilds: Guilds
var _admin: Admin
var _crafting: Crafting

# UI
var _ui: CanvasLayer
var _hud: Control
var _hp_bar: ProgressBar
var _exp_bar: ProgressBar
var _level_label: Label
var _coins_label: Label
var _toast: Label
var _toast_timer := 0.0
var _shop_panel: Panel
var _inventory_panel: Panel
var _class_panel: Panel

func _ready() -> void:
	_rng.randomize()
	_quests = Quests.new()
	_achievements = Achievements.new()
	_ideas = Ideas.new()
	_chat = ShadowChat.new()
	_guilds = Guilds.new()
	_admin = Admin.new()
	_crafting = Crafting.new()
	_build_world()
	_spawn_player()
	_spawn_enemies()
	_spawn_crystal()
	_build_ui()
	_update_hud()

## 3D-Welt bauen (Dorf: Boden, Häuser, Bäume, Wege — eigene Designs)
func _build_world() -> void:
	# Boden (große Ebene, dunkel-lila Gras)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAP_SIZE.x, MAP_SIZE.y)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.2, 0.35, 0.2)
	ground.material_override = ground_mat
	add_child(ground)
	# Boden-Kollision
	var ground_body := StaticBody3D.new()
	var ground_col := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(MAP_SIZE.x, 0.5, MAP_SIZE.y)
	ground_col.shape = ground_shape
	ground_col.position = Vector3(0, -0.25, 0)
	ground_body.add_child(ground_col)
	add_child(ground_body)
	# Häuser (Boxen mit Dach)
	for house_pos in [Vector3(-15, 0, -15), Vector3(15, 0, -15), Vector3(-15, 0, 15)]:
		_build_house(house_pos)
	# Bäume (Zylinder + Kugel)
	for i in 20:
		var tree_pos := Vector3(_rng.randf_range(-28, 28), 0, _rng.randf_range(-28, 28))
		if tree_pos.distance_to(Vector3.ZERO) < 5.0:
			continue
		_build_tree(tree_pos)
	# Weg (hellere Ebene in der Mitte)
	var path := MeshInstance3D.new()
	var path_plane := PlaneMesh.new()
	path_plane.size = Vector2(6, MAP_SIZE.y)
	path.mesh = path_plane
	var path_mat := StandardMaterial3D.new()
	path_mat.albedo_color = Color(0.5, 0.4, 0.25)
	path.material_override = path_mat
	path.position = Vector3(0, 0.02, 0)
	add_child(path)

func _build_house(pos: Vector3) -> void:
	# Hauskörper
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(5, 3, 4)
	body.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.45, 0.3)
	body.material_override = mat
	body.position = pos + Vector3(0, 1.5, 0)
	add_child(body)
	# Dach (Prisma)
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(5.5, 1.5, 4.5)
	roof.mesh = prism
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.7, 0.2, 0.2)
	roof.material_override = roof_mat
	roof.position = pos + Vector3(0, 3.7, 0)
	add_child(roof)
	# Kollision
	var col_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5, 3, 4)
	col.shape = shape
	col.position = pos + Vector3(0, 1.5, 0)
	col_body.add_child(col)
	add_child(col_body)

func _build_tree(pos: Vector3) -> void:
	# Stamm
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.35
	cyl.height = 2.0
	trunk.mesh = cyl
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.4, 0.25, 0.15)
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0, 1.0, 0)
	add_child(trunk)
	# Krone
	var crown := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.2
	sph.height = 2.4
	crown.mesh = sph
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(0.15, 0.45, 0.15)
	crown.material_override = crown_mat
	crown.position = pos + Vector3(0, 3.0, 0)
	add_child(crown)

func _spawn_player() -> void:
	player = ShadowPlayer3D.new()
	player.position = Vector3(0, 0, 5)
	add_child(player)
	player.hp_changed.connect(_on_hp_changed)
	player.exp_changed.connect(_on_exp_changed)
	player.level_changed.connect(_on_level_changed)
	player.coins_changed.connect(_on_coins_changed)
	player.inventory_changed.connect(_on_inventory_changed)
	player.died.connect(_on_player_died)
	# Klasse laden (falls gespeichert)
	var saved_class: String = GameClasses.load_class_id()
	if not saved_class.is_empty():
		player.set_class(saved_class)

func _spawn_enemies() -> void:
	for i in 6:
		_spawn_enemy(false, Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 20)))
	for i in 4:
		_spawn_enemy(true, Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 20)))

func _spawn_enemy(is_wolf: bool, pos: Vector3) -> ShadowEnemy3D:
	var enemy := ShadowEnemy3D.new()
	enemy.is_wolf = is_wolf
	if is_wolf:
		enemy.max_hp = 55
		enemy.damage = 10
		enemy.speed = 3.5
		enemy.exp_reward = 22
		enemy.coins_min = 2
		enemy.coins_max = 5
		enemy.drop_shard_chance = 0.45
		enemy.drop_potion_chance = 0.25
		enemy.drop_ore_chance = 0.15
	else:
		enemy.max_hp = 30
		enemy.damage = 6
		enemy.speed = 2.0
		enemy.exp_reward = 10
		enemy.coins_min = 1
		enemy.coins_max = 3
	enemy.position = pos
	add_child(enemy)
	_enemies.append(enemy)
	return enemy

func _spawn_crystal() -> void:
	_crystal = ShadowCrystal3D.new()
	_crystal.position = CRYSTAL_POS
	add_child(_crystal)

## 3D-Kampf: Spieler greift an (Reichweite je nach Klasse)
func _player_attack_3d(p: ShadowPlayer3D) -> void:
	var hit_any := false
	for node in get_tree().get_nodes_in_group("attackable"):
		if node is ShadowEnemy3D:
			var dist: float = p.global_position.distance_to(node.global_position)
			if dist <= p.attack_range + 0.6:
				var dmg: int = _calc_damage(p, node, false)
				node.take_damage(dmg)
				hit_any = true
		elif node is ShadowCrystal3D:
			var dist: float = p.global_position.distance_to(node.global_position)
			if dist <= p.attack_range + 0.6:
				node.take_damage(p.attack_damage)
				hit_any = true
	if hit_any:
		_show_toast("Angriff!")

## Schaden berechnen (mit Boni, Krit, PvP)
func _calc_damage(p: ShadowPlayer3D, target: Node3D, is_pvp: bool) -> int:
	var base: int = p.attack_damage
	var is_boss: bool = target is ShadowEnemy3D and target.scale.x > 1.5
	var result: Array = Bonuses.calc_damage(base, p.get_all_bonuses(), is_pvp, is_boss, _rng)
	var dmg: int = int(result[0])
	p.total_damage_dealt += dmg
	return dmg

## Magier-Skill (Schatten-Blitz, AoE)
func _magier_skill_3d(p: ShadowPlayer3D) -> void:
	var base: int = 20 + p.level * 3 + p.attack_damage
	for node in get_tree().get_nodes_in_group("attackable"):
		if node is ShadowEnemy3D:
			var dist: float = p.global_position.distance_to(node.global_position)
			if dist <= 7.0:
				node.take_damage(int(base))
		elif node is ShadowCrystal3D:
			var dist: float = p.global_position.distance_to(node.global_position)
			if dist <= 7.0:
				node.take_damage(int(base))

## Spezial-Attacke (Skill 2, ab Level 5)
func _special_skill_3d(p: ShadowPlayer3D) -> void:
	match p.class_id:
		"krieger":
			for node in get_tree().get_nodes_in_group("attackable"):
				if node is ShadowEnemy3D:
					var dist: float = p.global_position.distance_to(node.global_position)
					if dist <= 6.0:
						node.take_damage(15 + p.level * 4 + p.attack_damage)
		"klinge":
			var nearest: ShadowEnemy3D = null
			var best: float = 999.0
			for node in get_tree().get_nodes_in_group("attackable"):
				if node is ShadowEnemy3D:
					var d: float = p.global_position.distance_to(node.global_position)
					if d < best:
						best = d
						nearest = node
			if nearest:
				nearest.take_damage((15 + p.level * 4 + p.attack_damage) * 2)
		"magier":
			var nearest2: ShadowEnemy3D = null
			var best2: float = 999.0
			for node in get_tree().get_nodes_in_group("attackable"):
				if node is ShadowEnemy3D:
					var d: float = p.global_position.distance_to(node.global_position)
					if d < best2 and d <= 10.0:
						best2 = d
						nearest2 = node
			if nearest2:
				nearest2.take_damage(30 + p.level * 5 + p.attack_damage)
		"heiler":
			p.heal(100)

## Gegner gestorben: EXP, Münzen, Drops, Quests, Erfolge, Gilde
func _enemy_died_3d(enemy: ShadowEnemy3D) -> void:
	player.gain_exp(enemy.exp_reward)
	player.add_coins(_rng.randi_range(enemy.coins_min, enemy.coins_max))
	# Drops
	if _rng.randf() < enemy.drop_shard_chance:
		player.add_item("shard", 1)
		_quests.record("shard", 1)
	if _rng.randf() < enemy.drop_potion_chance:
		player.add_item("potion", 1)
	if _rng.randf() < enemy.drop_ore_chance:
		player.add_item("ore", 1)
		_quests.record("ore", 1)
	if _rng.randf() < enemy.drop_heart_chance:
		player.add_item("heart", 1)
		_quests.record("heart", 1)
	# Quests + Erfolge
	if enemy.is_wolf:
		_quests.record("wolf", 1)
		_achievements.record("wolf", 1)
	else:
		_quests.record("slime", 1)
		_achievements.record("slime", 1)
	_guilds.add_exp(1)
	# Neuen Gegner spawnen (Welt bleibt belebt)
	_enemies.erase(enemy)
	var is_wolf: bool = enemy.is_wolf
	_spawn_enemy(is_wolf, Vector3(_rng.randf_range(-20, 20), 0, _rng.randf_range(-20, 20)))

## Kristall zerschlagen: Münzen + EXP, Quest, Erfolg
func _crystal_smashed_3d(crystal: ShadowCrystal3D) -> void:
	player.add_coins(_rng.randi_range(5, 10))
	player.gain_exp(25)
	_quests.record("crystal", 1)
	_achievements.record("crystal", 1)
	_show_toast("Kristall zerschlagen! +Münzen, +25 EXP")

## UI (HUD + Panels, Control-basiert wie in 2D)
func _build_ui() -> void:
	_ui = $UI
	# HUD (oben links)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hud.position = Vector2(16, 16)
	_ui.add_child(_hud)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 22)
	_hp_bar.position = Vector2(0, 0)
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hud.add_child(_hp_bar)
	_exp_bar = ProgressBar.new()
	_exp_bar.custom_minimum_size = Vector2(220, 14)
	_exp_bar.position = Vector2(0, 26)
	_exp_bar.max_value = 100
	_exp_bar.value = 0
	_hud.add_child(_exp_bar)
	_level_label = Label.new()
	_level_label.position = Vector2(0, 44)
	_level_label.add_theme_font_size_override("font_size", 20)
	_level_label.text = "Level 1"
	_hud.add_child(_level_label)
	_coins_label = Label.new()
	_coins_label.position = Vector2(0, 68)
	_coins_label.add_theme_font_size_override("font_size", 20)
	_coins_label.text = "0 Münzen"
	_hud.add_child(_coins_label)
	# Toast (Mitte unten)
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position = Vector2(-200, -120)
	_toast.custom_minimum_size = Vector2(400, 40)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 20)
	_toast.visible = false
	_ui.add_child(_toast)
	# Buttons (rechts unten): ANGRIFF, SKILL, TASCHE, SHOP
	_build_action_buttons()
	# Shop-Panel + Inventar-Panel + Klassen-Panel
	_build_shop_panel()
	_build_inventory_panel()
	_build_class_panel()
	# Klassen-Auswahl am Start (wenn keine Klasse gespeichert)
	if GameClasses.load_class_id().is_empty():
		_class_panel.visible = true

func _build_action_buttons() -> void:
	var attack_btn := Button.new()
	attack_btn.text = "ANGRIFF"
	attack_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack_btn.position = Vector2(-260, -120)
	attack_btn.custom_minimum_size = Vector2(120, 60)
	attack_btn.pressed.connect(func() -> void: player.try_attack())
	_ui.add_child(attack_btn)
	var skill_btn := Button.new()
	skill_btn.text = "SKILL"
	skill_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skill_btn.position = Vector2(-130, -120)
	skill_btn.custom_minimum_size = Vector2(120, 60)
	skill_btn.pressed.connect(func() -> void: player.use_skill())
	_ui.add_child(skill_btn)
	var bag_btn := Button.new()
	bag_btn.text = "TASCHE"
	bag_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bag_btn.position = Vector2(-260, -190)
	bag_btn.custom_minimum_size = Vector2(120, 50)
	bag_btn.pressed.connect(_toggle_inventory)
	_ui.add_child(bag_btn)
	var shop_btn := Button.new()
	shop_btn.text = "SHOP"
	shop_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	shop_btn.position = Vector2(-130, -190)
	shop_btn.custom_minimum_size = Vector2(120, 50)
	shop_btn.pressed.connect(_toggle_shop)
	_ui.add_child(shop_btn)

func _build_shop_panel() -> void:
	_shop_panel = Panel.new()
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.custom_minimum_size = Vector2(360, 300)
	_shop_panel.position = Vector2(-180, -150)
	_shop_panel.visible = false
	_ui.add_child(_shop_panel)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16
	vbox.offset_top = 14
	vbox.offset_right = -16
	vbox.offset_bottom = -14
	_shop_panel.add_child(vbox)
	var title := Label.new()
	title.text = "Shop"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	for item in [["Heiltrank", "potion", 10], ["Schwert +3", "sword", 50], ["Schutz-Stein", "stone", 25]]:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s - %d Münzen" % [item[0], item[2]]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var btn := Button.new()
		btn.text = "Kaufen"
		btn.custom_minimum_size = Vector2(90, 40)
		var item_id: String = item[1]
		var price: int = item[2]
		btn.pressed.connect(func() -> void: _buy_shop_item(item_id, price))
		row.add_child(btn)
		vbox.add_child(row)
	var close_btn := Button.new()
	close_btn.text = "Schliessen"
	close_btn.pressed.connect(_toggle_shop)
	vbox.add_child(close_btn)

func _buy_shop_item(item_id: String, price: int) -> void:
	if player.coins < price:
		_show_toast("Nicht genug Schatten-Münzen! (%d nötig)" % price)
		return
	player.coins -= price
	player.coins_changed.emit(player.coins)
	if item_id == "sword":
		player.attack_damage += 3
		_show_toast("Schwert +3 Schaden gekauft!")
	else:
		player.add_item(item_id, 1)
		_show_toast("Gekauft!")

func _build_inventory_panel() -> void:
	_inventory_panel = Panel.new()
	_inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	_inventory_panel.custom_minimum_size = Vector2(360, 300)
	_inventory_panel.position = Vector2(-180, -150)
	_inventory_panel.visible = false
	_ui.add_child(_inventory_panel)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16
	vbox.offset_top = 14
	vbox.offset_right = -16
	vbox.offset_bottom = -14
	_inventory_panel.add_child(vbox)
	var title := Label.new()
	title.text = "Tasche"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var inv_label := Label.new()
	inv_label.name = "InvLabel"
	inv_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(inv_label)
	var potion_btn := Button.new()
	potion_btn.text = "Trank benutzen"
	potion_btn.pressed.connect(func() -> void: player.use_potion())
	vbox.add_child(potion_btn)
	var close_btn := Button.new()
	close_btn.text = "Schliessen"
	close_btn.pressed.connect(_toggle_inventory)
	vbox.add_child(close_btn)

func _build_class_panel() -> void:
	_class_panel = Panel.new()
	_class_panel.set_anchors_preset(Control.PRESET_CENTER)
	_class_panel.custom_minimum_size = Vector2(400, 320)
	_class_panel.position = Vector2(-200, -160)
	_class_panel.visible = false
	_ui.add_child(_class_panel)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16
	vbox.offset_top = 14
	vbox.offset_right = -16
	vbox.offset_bottom = -14
	_class_panel.add_child(vbox)
	var title := Label.new()
	title.text = "Wähle deine Klasse"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	for class_id in ["krieger", "klinge", "magier", "heiler"]:
		var def: Dictionary = GameClasses.get_def(class_id)
		var btn := Button.new()
		btn.text = "%s — %s" % [def["name"], def["desc"]]
		btn.custom_minimum_size = Vector2(0, 44)
		var cid: String = class_id
		btn.pressed.connect(func() -> void: _apply_class(cid))
		vbox.add_child(btn)

func _apply_class(class_id: String) -> void:
	player.set_class(class_id)
	_class_panel.visible = false
	_show_toast("Klasse gewählt: %s!" % GameClasses.get_def(class_id)["name"])

func _toggle_shop() -> void:
	_shop_panel.visible = not _shop_panel.visible
	_inventory_panel.visible = false

func _toggle_inventory() -> void:
	_inventory_panel.visible = not _inventory_panel.visible
	_shop_panel.visible = false
	if _inventory_panel.visible:
		var inv_label: Label = _inventory_panel.get_node("VBox/InvLabel")
		var lines: Array[String] = []
		for item_id in ["shard", "potion", "ore", "heart", "strong_potion", "stone", "shop_key"]:
			var item_name: String = {"shard": "Schatten-Splitter", "potion": "Heiltrank", "ore": "Schatten-Erz", "heart": "Schatten-Herz", "strong_potion": "Starker Heiltrank", "stone": "Schutz-Stein", "shop_key": "Schlüssel"}.get(item_id, item_id)
			lines.append("%s: %d" % [item_name, int(player.inventory.get(item_id, 0))])
		inv_label.text = "\n".join(lines)

func _update_hud() -> void:
	_hp_bar.max_value = player.max_hp
	_hp_bar.value = player.hp
	_exp_bar.max_value = player.exp_needed
	_exp_bar.value = player.exp
	_level_label.text = "Level %d" % player.level
	_coins_label.text = "%d Münzen" % player.coins

func _on_hp_changed(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp

func _on_exp_changed(exp: int, exp_needed: int) -> void:
	_exp_bar.max_value = exp_needed
	_exp_bar.value = exp

func _on_level_changed(level: int) -> void:
	_level_label.text = "Level %d" % level
	_show_toast("Level-Up! Du bist jetzt Level %d!" % level)

func _on_coins_changed(coins: int) -> void:
	_coins_label.text = "%d Münzen" % coins

func _on_inventory_changed(inventory: Dictionary) -> void:
	pass

func _on_player_died() -> void:
	_show_toast("Du bist gestorben! Respawn im Dorf.")

func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast_timer = 2.5

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast.visible = false
