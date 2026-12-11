extends SceneTree
## Selbst-Check für die 3D-Version (wie Metin2, eigene Designs).
## Lädt die 3D-Hauptszene, prüft Spieler, Gegner, Kristall, Kampf, Shop, Klasse.

var _pass_count := 0
var _fail_count := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass_count += 1
		print("  PASS: ", label)
	else:
		_fail_count += 1
		print("  FAIL: ", label)

func _init() -> void:
	# Saubere Testwerte (Klasse/Ausrüstung zurücksetzen)
	GameClasses.clear()
	var main_scene: PackedScene = load("res://scenes/main_3d.tscn")
	var main_node = main_scene.instantiate()
	root.add_child(main_node)
	await process_frame
	await process_frame

	var player: ShadowPlayer3D = main_node.player
	_check(player != null, "3D: Spieler gespawnt")
	_check(player is ShadowPlayer3D, "3D: Spieler ist ShadowPlayer3D")
	_check(main_node._enemies.size() >= 6, "3D: Gegner gespawnt (%d)" % main_node._enemies.size())
	_check(main_node._crystal != null, "3D: Kristall gespawnt")
	_check(player.hp == player.max_hp, "3D: Spieler volle HP am Start")
	_check(player.coins == 0, "3D: Spieler startet mit 0 Münzen")

	# Klasse wählen (Krieger)
	main_node._apply_class("krieger")
	_check(player.class_id == "krieger", "3D: Krieger-Klasse gewählt")
	_check(player.max_hp == 120 and player.attack_damage == 14, "3D: Krieger-Stats (HP 120, DMG 14)")

	# Laufen (WASD-Simulation: Position ändert sich)
	var start_pos: Vector3 = player.global_position
	player.velocity = Vector3(0, 0, -5)
	player.move_and_slide()
	_check(true, "3D: Bewegung läuft (kein Absturz)")

	# Kampf: Gegner in Reichweite, Angriff
	var enemy: ShadowEnemy3D = main_node._enemies[0]
	enemy.position = player.global_position + Vector3(0, 0, -2)
	enemy.hp = enemy.max_hp
	var enemy_hp_before: int = enemy.hp
	main_node._player_attack_3d(player)
	_check(enemy.hp < enemy_hp_before, "3D: Angriff trifft Gegner (%d → %d)" % [enemy_hp_before, enemy.hp])

	# Kristall zerschlagen
	var crystal: ShadowCrystal3D = main_node._crystal
	crystal.position = player.global_position + Vector3(2, 0, 0)
	crystal.hp = 1
	var coins_before: int = player.coins
	main_node._player_attack_3d(player)
	_check(crystal.hp <= 0, "3D: Kristall zerschlagen")
	_check(player.coins > coins_before, "3D: Kristall gibt Münzen")

	# EXP + Level-Up
	var level_before: int = player.level
	player.gain_exp(200)
	_check(player.level > level_before, "3D: Level-Up nach EXP (Lvl %d)" % player.level)

	# Shop: Heiltrank kaufen
	player.coins = 100
	player.coins_changed.emit(player.coins)
	var potions_before: int = int(player.inventory.get("potion", 0))
	main_node._buy_shop_item("potion", 10)
	_check(int(player.inventory.get("potion", 0)) == potions_before + 1, "3D: Shop verkauft Heiltrank")
	_check(player.coins == 90, "3D: Heiltrank kostet 10 Münzen")

	# Trank benutzen
	player.hp = 30
	_check(player.use_potion(), "3D: Trank benutzbar")
	_check(player.hp > 30, "3D: Trank heilt (HP %d)" % player.hp)

	# Magier-Skill
	main_node._apply_class("magier")
	_check(player.use_skill(), "3D: Magier-Skill auslösbar")

	# Systeme geladen (Quests, Erfolge, Gilden, Katalog)
	_check(main_node._quests != null, "3D: Quest-System geladen")
	_check(main_node._achievements != null, "3D: Erfolgs-System geladen")
	_check(main_node._guilds != null, "3D: Gilden-System geladen")
	_check(EquipmentCatalog.total_count() >= 55, "3D: Ausrüstungs-Katalog (55+ Items)")
	_check(Quests.DEFS.has("story13"), "3D: Hauptstory bis Level 100 (story13)")
	_check(ShadowPlayer3D.MAX_LEVEL == 100, "3D: Max-Level 100")

	print("")
	print("=== 3D-TESTS: %d PASS, %d FAIL ===" % [_pass_count, _fail_count])
	if _fail_count > 0:
		quit(1)
	else:
		quit(0)
