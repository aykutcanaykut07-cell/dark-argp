extends SceneTree
## Çalıştırma: godot --headless --path . -s tests/run_tests.gd

const SaveStore := preload("res://scripts/core/save_store.gd")
const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const SettingsScript := preload("res://scripts/core/settings.gd")
const Player := preload("res://scripts/game/player.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Layout := preload("res://scripts/core/control_layout.gd")
const Progression := preload("res://scripts/combat/progression.gd")
const Passives := preload("res://scripts/combat/passives.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Fighter := preload("res://scripts/combat/fighter.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Brain := preload("res://scripts/enemy/brain.gd")
const Types := preload("res://scripts/enemy/enemy_types.gd")
const NavGrid := preload("res://scripts/enemy/nav_grid.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Encounter := preload("res://scripts/game/encounter.gd")
const PATH := "user://test_save.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	_test_save()
	_test_settings()
	_test_profiles()
	_test_perf()
	_test_movement()
	_test_attacks()
	_test_defense()
	_test_hit_math()
	_test_quick_reactions()
	_test_skills()
	_test_classes()
	_test_controls()
	_test_progression()
	_test_enemy_rules()
	_test_brain()
	_test_paths()
	_test_waves()
	_cleanup()
	if failures == 0:
		print("TESTS PASSED %d" % checks)
		quit(0)
	else:
		print("TESTS FAILED %d/%d" % [failures, checks])
		quit(1)


func check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("BASARISIZ: " + name)


func _cleanup() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)


func _corrupt() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{bozuk")
	file.close()


func _test_save() -> void:
	_cleanup()
	var store := SaveStore.new(PATH)
	check(store.load_data({"gold": 1})["gold"] == 1, "dosya yokken varsayilan")
	check(store.save({"gold": 5}) == OK, "ilk kayit")
	check(int(store.load_data({})["gold"]) == 5, "kayit geri okunuyor")
	check(store.save({"gold": 9}) == OK, "ikinci kayit")
	check(int(store.load_data({})["gold"]) == 9, "yeni kayit eskisinin yerini aliyor")
	_corrupt()
	check(int(store.load_data({})["gold"]) == 5, "bozuk dosyada yedege donus")
	check(store.save({"gold": 11}) == OK, "bozuk dosyanin ustune kayit")
	_corrupt()
	check(int(store.load_data({})["gold"]) == 5, "bozuk dosya yedegi ezmiyor")


func _test_settings() -> void:
	var clean: Dictionary = SettingsScript.sanitize({"profile": "ultra", "fps_limit": "abc"})
	check(clean["profile"] == "medium", "gecersiz profil")
	check(clean["fps_limit"] == 60, "gecersiz kare siniri")
	clean = SettingsScript.sanitize({"profile": "high", "fps_limit": 30.0})
	check(clean["profile"] == "high" and clean["fps_limit"] == 30, "gecerli ayarlar korunuyor")


func _test_profiles() -> void:
	var keys: Array = Profiles.DATA["medium"].keys()
	for id: String in Profiles.ORDER:
		check(Profiles.DATA[id].has_all(keys), "profil anahtarlari: " + id)
	check(Profiles.next_id("high") == "low", "profil dongusu")


func _test_movement() -> void:
	check(TouchControls.stick_value(Vector2(5, 0), 110.0) == Vector2.ZERO, "olu bolge")
	check(is_equal_approx(TouchControls.stick_value(Vector2(0, -500), 110.0).length(), 1.0), "joystick siniri")
	check(Player.target_speed(0.0, true) == 0.0, "girdi yokken dur")
	check(Player.target_speed(0.3, false) == Player.WALK_SPEED, "az itince yuru")
	check(Player.target_speed(1.0, false) == Player.JOG_SPEED, "tam itince kos")
	check(Player.target_speed(1.0, true) == Player.SPRINT_SPEED, "hizli kosu")
	check(Player.gait(0.0) == "Idle" and Player.gait(Player.SPRINT_SPEED) == "Sprint", "animasyon secimi")


func _test_perf() -> void:
	var monitor := PerfMonitor.new()
	for i in 99:
		monitor.add_frame(0.02)
	monitor.add_frame(0.1)
	check(absf(monitor.average_fps() - 100.0 / 2.08) < 0.1, "ortalama FPS")
	check(absf(monitor.low_fps() - 10.0) < 0.1, "en yavas yuzde bir")
	check(monitor.spike_text().contains(">40 ms: 1 (ilk 30 sn: 1) | >50 ms: 1 | >70 ms: 1 | <28 ms: 99"), "kare dagilimi")


func _advance(fighter: RefCounted, seconds: float) -> void:
	for i in int(round(seconds * 60.0)):
		fighter.update(1.0 / 60.0)


func _test_attacks() -> void:
	var fighter := Fighter.new()
	fighter.request_attack("light")
	check(fighter.state == &"attack" and fighter.move == "light1", "hafif saldiri basliyor")
	check(not fighter.hit_active() and fighter.winding_up(), "hazirlikta vurus yok")
	_advance(fighter, 0.25)
	check(fighter.hit_active(), "vurus penceresi acik")
	fighter.request_attack("light")
	check(fighter.move == "light1", "erken basis beklemede")
	_advance(fighter, 0.2)
	check(fighter.move == "light2", "kombo ikinci vurus")
	_advance(fighter, 0.5)
	fighter.request_attack("light")
	check(fighter.move == "light3", "kombo ucuncu vurus")
	_advance(fighter, 1.2)
	check(fighter.state == &"free", "kombo sonunda serbest")
	fighter = Fighter.new()
	fighter.request_attack("heavy")
	check(fighter.move == "heavy" and is_equal_approx(fighter.stamina, 100.0 - 22.0), "agir saldiri dayaniklilik harciyor")
	fighter.cancel_for_movement()
	check(fighter.state == &"attack", "vurustan once hareketle kesilmiyor")
	_advance(fighter, 0.9)
	fighter.cancel_for_movement()
	check(fighter.state == &"free", "toparlanma hareketle kesiliyor")
	fighter.stamina = 5.0
	fighter.request_attack("heavy")
	check(fighter.state == &"free", "dayaniklilik yetmezse saldiri yok")
	_advance(fighter, 4.0)
	check(is_equal_approx(fighter.stamina, 100.0), "dayaniklilik doluyor")


func _test_defense() -> void:
	var fighter := Fighter.new()
	fighter.request_dodge()
	check(fighter.state == &"dodge", "yuvarlanma basliyor")
	_advance(fighter, 0.2)
	check(fighter.receive(30.0, true) == "dodged" and fighter.health == 100.0, "yuvarlanirken hasar yok")
	_advance(fighter, 0.35)
	check(fighter.receive(30.0, true) == "hit" and fighter.health == 70.0, "yuvarlanma sonunda savunmasiz")

	fighter = Fighter.new()
	fighter.set_block(true)
	_advance(fighter, 0.05)
	check(fighter.receive(20.0, true) == "parried" and fighter.counter_left > 0.0, "zamaninda blok karsi savunma")
	fighter.set_block(false)
	_advance(fighter, 0.1)
	fighter.request_attack("light")
	check(fighter.move == "counter", "karsi saldiri")

	fighter = Fighter.new()
	fighter.set_block(true)
	_advance(fighter, 0.6)
	check(fighter.receive(20.0, true) == "blocked" and fighter.health == 96.0, "gec blok hasari azaltiyor")
	check(fighter.receive(20.0, false) == "hit" and fighter.health == 76.0, "arkadan vurus bloklanmiyor")

	fighter = Fighter.new()
	fighter.set_block(true)
	_advance(fighter, 0.05)
	fighter.set_block(false)
	_advance(fighter, 0.05)
	fighter.set_block(true)
	_advance(fighter, 0.05)
	check(fighter.receive(20.0, true) == "blocked", "blok tusuna art arda basmak karsi savunma vermiyor")

	fighter = Fighter.new(20.0)
	check(fighter.receive(50.0, true) == "dead" and fighter.health == 0.0, "olum")
	check(fighter.receive(50.0, true) == "ignored", "olu hasar almaz")
	fighter.request_attack("light")
	check(fighter.state == &"dead", "olu saldiramaz")
	_advance(fighter, Rules.RESPAWN_TIME + 0.1)
	check(fighter.state == &"free" and fighter.health == 20.0, "yeniden dogus")


func _test_hit_math() -> void:
	check(Rules.damage(20.0, 0.9, 0.5, false)["amount"] == 20.0, "normal hasar")
	check(Rules.damage(20.0, 0.01, 0.5, false)["amount"] == 35.0, "kritik hasar")
	check(Rules.damage(20.0, 0.9, 0.5, true)["crit"], "karsi saldiri kesin kritik")
	var origin := Vector3.ZERO
	check(Rules.in_arc(origin, 0.0, Vector3(0, 0, 2), 2.2, 130.0, 0.45), "onde ve menzilde")
	check(not Rules.in_arc(origin, 0.0, Vector3(0, 0, -2), 2.2, 130.0, 0.45), "arkada")
	check(not Rules.in_arc(origin, 0.0, Vector3(0, 0, 3), 2.2, 130.0, 0.45), "menzil disi")
	check(Rules.in_arc(origin, PI / 2.0, Vector3(2, 0, 0), 2.2, 130.0, 0.45), "yon hesabi")


func _test_classes() -> void:
	for id: String in Classes.ORDER:
		var kit: Dictionary = Classes.DATA[id]
		var moves: Array = [kit["light"], kit["heavy"], kit["counter"]] + kit["skills"]
		check(moves.all(func(move: String) -> bool: return Rules.MOVES.has(move)), "sinif hareketleri tanimli: " + id)
		check(kit["skills"].size() == 3 and kit["skills"].all(func(skill: String) -> bool: return Skills.DATA.has(skill)), "uc yetenek: " + id)
		check(moves.all(func(move: String) -> bool:
			var data: Dictionary = Rules.MOVES[move]
			return Rules.MOVES.has(data["next"]) and data["hit_start"] < data["hit_end"] and data["hit_end"] < data["end"]
		), "vurus zamanlari tutarli: " + id)
	var fighter := Fighter.new(80.0)
	fighter.light_move = "spark1"
	fighter.heavy_move = "orb"
	fighter.counter_move = "mage_counter"
	fighter.request_attack("light")
	check(fighter.move == "spark1", "buyucu hafif saldirisi")
	_advance(fighter, 0.4)
	fighter.request_attack("light")
	check(fighter.move == "spark2", "buyu kombosu")
	_advance(fighter, 1.0)
	fighter.request_attack("heavy")
	check(fighter.move == "orb", "buyucu agir saldirisi")
	_advance(fighter, 1.3)
	fighter.counter_left = 1.0
	fighter.request_attack("light")
	check(fighter.move == "mage_counter" and Rules.MOVES[fighter.move]["crit"], "buyucu karsi saldirisi")
	check(SettingsScript.sanitize({"class": "kral"})["class"] == "warrior", "gecersiz sinif")
	check(SettingsScript.sanitize({"class": "hunter"})["class"] == "hunter", "sinif secimi korunuyor")
	check(not Types.resists("attack", true, "orb") and not Types.resists("attack", true, "knife_heavy"), "agir mermiler sarsar")
	check(Types.resists("attack", true, "knife1"), "hafif bicak saldiran yagmaciyi kesmez")


func _test_controls() -> void:
	var screen := Vector2(1560, 720)
	var ids: Array = Layout.DEFAULT.keys()
	for a in ids.size():
		for b in range(a + 1, ids.size()):
			var gap := Layout.center({}, ids[a], screen).distance_to(Layout.center({}, ids[b], screen))
			check(gap > Layout.radius({}, ids[a]) + Layout.radius({}, ids[b]), "varsayilan dugmeler cakismaz: %s %s" % [ids[a], ids[b]])
	var moved: Dictionary = Layout.moved({}, "light", Vector2(1000, 400), screen)
	check(Layout.center(moved, "light", screen).is_equal_approx(Vector2(1000, 400)), "dugme tasinir")
	var stick: Dictionary = Layout.moved({}, "stick", Vector2(300, 500), screen)
	check(Layout.center(stick, "stick", screen).is_equal_approx(Vector2(300, 500)), "joystick tasinir")
	var outside: Vector2 = Layout.center(Layout.moved({}, "light", Vector2(9999, -50), screen), "light", screen)
	check(outside.is_equal_approx(Vector2(1460, 100)), "dugme ekranda kalir")
	var big: Dictionary = {}
	for i in 20:
		big = Layout.scaled(big, "dodge", 1)
	check(is_equal_approx(Layout.scale_of(big, "dodge"), Layout.MAX_SCALE), "boyut ust siniri")
	for i in 20:
		big = Layout.scaled(big, "dodge", -1)
	check(is_equal_approx(Layout.radius(big, "dodge"), 70.0 * Layout.MIN_SCALE), "boyut alt siniri")
	var clean: Dictionary = SettingsScript.sanitize({"controls": {"light": [200.0, 180.0, 9.0], "yok": [1, 2, 3], "dodge": "x", "block": [1.0, NAN, 1.0]},
		"slots": {"mage": [2.0, 0.0, 1.0], "hunter": [1, 1, 2]}})
	check(clean["controls"].keys() == ["light"] and is_equal_approx(clean["controls"]["light"][2], Layout.MAX_SCALE), "bozuk duzen ayiklanir")
	check(clean["slots"].keys() == ["mage"] and clean["slots"]["mage"] == [2, 0, 1], "bozuk yuva sirasi ayiklanir")
	check(Layout.ordered(["a", "b", "c"], [2, 0, 1]) == ["c", "a", "b"], "yetenek sirasi")
	check(TouchControls.aim_value(Vector2(10, 0)) == Vector2.ZERO and TouchControls.aim_value(Vector2(0, -90)) == Vector2.UP, "surukleme nisani")


func _test_progression() -> void:
	var hero: Dictionary = Progression.new_character("warrior")
	var stats: Dictionary = Progression.compute(hero, "warrior")
	check(is_equal_approx(Progression.damage_factor(stats, "light1"), 1.0) and stats["health"] == 0.0, "yeni karakter degismez")
	check(Progression.add_xp(hero, 39) == 0 and Progression.add_xp(hero, 1) == 1 and hero["level"] == 2 and hero["xp"] == 0, "seviye atlama")
	check(Progression.add_xp(hero, 70 + 100) == 2 and hero["level"] == 4, "bir seferde iki seviye")
	var left: Dictionary = Progression.points(hero)
	check(left["attribute"] == 9 and left["skill"] == 3 and left["passive"] == 3, "seviye puanlari")
	for i in 20:
		Progression.spend_attribute(hero, "str")
	check(hero["str"] == 9 and not Progression.spend_attribute(hero, "dex"), "nitelik puani biter")
	check(Progression.raise_skill(hero, "ember") and not Progression.raise_skill(hero, "meteor"), "yalniz kendi yetenegi")
	check(not Progression.take_passive(hero, "warrior", "str5") and not Progression.take_passive(hero, "warrior", "str0"), "baglantisiz veya kok alinmaz")
	check(Progression.take_passive(hero, "warrior", "str2") and Progression.take_passive(hero, "warrior", "str4")
		and Progression.take_passive(hero, "warrior", "str5"), "kol boyunca alinir")
	check(not Progression.take_passive(hero, "warrior", "str1"), "pasif puani biter")
	stats = Progression.compute(hero, "warrior")
	check(stats["health"] == 36.0 + 40.0 and stats["life_kill"] == 6.0, "can ve oldurme bonusu")
	# Ana nitelik %18, Ağır El %8, Yıkılmaz %10.
	check(is_equal_approx(Progression.damage_factor(stats, "light1"), 1.36), "hasar carpani")
	check(is_equal_approx(Progression.damage_factor(stats, "ember"), 1.51), "yetenek seviyesi hasari")
	check(is_equal_approx(Progression.cooldown_scale(stats, "ember"), 0.95), "yetenek seviyesi beklemesi")
	var copy: Dictionary = Progression.sanitize(JSON.parse_string(JSON.stringify(hero)), "warrior")
	check(copy == hero, "kayit okununca ayni karakter")
	var cheat: Dictionary = Progression.sanitize({"level": 2, "str": 50, "skills": {"ember": 5},
		"passives": ["str5", "yok"]}, "warrior")
	check(cheat["level"] == 2 and cheat["str"] == 0 and cheat["skills"]["ember"] == 1 and cheat["passives"].is_empty(), "gecersiz dagitim sifirlanir")
	check(Progression.sanitize("bozuk", "mage")["level"] == 1, "bozuk kayit")
	Progression.reset(hero)
	check(hero["level"] == 4 and Progression.points(hero)["attribute"] == 9 and hero["passives"].is_empty(), "puan sifirlama")
	for id: String in Passives.DATA:
		check(Passives.DATA[id]["links"].all(func(other: String) -> bool: return Passives.DATA.has(other)), "dugum baglantisi: " + id)
	for class_id: String in Classes.ORDER:
		var full: Dictionary = Progression.new_character(class_id)
		full["level"] = Progression.MAX_LEVEL
		var grew := true
		while grew:
			grew = false
			for id: String in Passives.DATA:
				grew = Progression.take_passive(full, class_id, id) or grew
		check(full["passives"].size() == Passives.DATA.size() - 1, "butun agac ulasilabilir: " + class_id)
	var fighter := Fighter.new(100.0)
	fighter.cooldown_scales["ember"] = 0.5
	fighter.request_skill("ember")
	check(is_equal_approx(fighter.cooldown_left("ember"), 3.0), "kisalan bekleme")
	fighter = Fighter.new(100.0)
	fighter.dodge_cost = 10.0
	fighter.request_dodge()
	check(fighter.stamina == 90.0, "ucuz yuvarlanma")
	check(Rules.damage(10.0, 0.3, 0.5, false, 0.35, 2.0)["amount"] == 20.0, "ek kritik sansi ve hasari")


func _test_enemy_rules() -> void:
	var fighter := Fighter.new()
	fighter.set_block(true)
	_advance(fighter, 0.05)
	check(fighter.receive(36.0, true, true, false) == "hit" and fighter.health == 64.0, "agir darbe bloklanamaz")
	fighter = Fighter.new(30.0)
	fighter.respawns = false
	fighter.receive(99.0, true)
	_advance(fighter, Rules.RESPAWN_TIME + 1.0)
	check(fighter.state == &"dead", "dusman yeniden dogmaz")
	fighter.revive()
	check(fighter.state == &"free" and fighter.health == 30.0, "yeni dalgada dirilir")
	check(not Types.resists("none", true, "light1"), "suruklenen her vurusla sarsilir")
	check(Types.resists("attack", true, "light1") and not Types.resists("attack", false, "light1"), "yagmaci yalniz saldirirken direnir")
	check(Types.resists("full", false, "light1") and not Types.resists("full", true, "heavy"), "cellat agir vurusla sarsilir")


func _info(distance: float, seen: bool, changes: Dictionary = {}) -> Dictionary:
	var info := {"distance": distance, "perceived": seen, "clear_line": seen, "free": true,
		"can_attack": true, "target_alive": true, "health_ratio": 1.0}
	info.merge(changes, true)
	return info


func _think(brain: RefCounted, info: Dictionary, seconds: float) -> Array:
	var actions := []
	for i in int(round(seconds * 60.0)):
		var action: String = brain.decide(1.0 / 60.0, info)["action"]
		if not actions.has(action):
			actions.append(action)
	return actions


func _test_brain() -> void:
	check(Brain.perceives(3.0, 180.0, false, 9.0), "yakindakini duyar")
	check(Brain.perceives(8.0, 0.0, true, 9.0), "onundekini gorur")
	check(not Brain.perceives(8.0, 120.0, true, 9.0), "arkasindakini gormez")
	check(not Brain.perceives(8.0, 0.0, false, 9.0), "sutun arkasini gormez")
	check(not Brain.perceives(10.0, 0.0, true, 9.0), "menzil disini gormez")

	var brain := Brain.new(Types.DATA["husk"], 1)
	brain.reset(false)
	check(brain.decide(0.1, _info(12.0, false))["action"] == "patrol", "fark etmeden devriye")
	check(brain.decide(0.1, _info(6.0, true))["action"] == "alert", "fark edince once tepki suresi")
	check(_think(brain, _info(6.0, true), 0.8).has("approach"), "sonra yaklasir")
	check(_think(brain, _info(1.0, true), 3.0).has("attack"), "menzilde saldirir")
	check(not _think(brain, _info(6.0, false), 3.0).has("patrol"), "kaybedince bir sure arar")
	check(_think(brain, _info(6.0, false), 2.0).has("patrol"), "sonra vazgecer")
	brain.reset(true)
	var waiting := _think(brain, _info(3.4, true, {"can_attack": false}), 1.5)
	check(waiting.has("circle") and not waiting.has("attack"), "sirasini beklerken cevrede dolasir")

	brain = Brain.new(Types.DATA["cultist"], 2)
	brain.reset(true)
	check(_think(brain, _info(3.0, true), 1.0).has("retreat"), "buyucu yakindan kacar")
	check(_think(brain, _info(11.0, true), 1.0) == ["approach"], "buyucu menzile girer")
	check(_think(brain, _info(7.0, true), 3.0).has("attack"), "buyucu uzaktan saldirir")

	brain = Brain.new(Types.DATA["raider"], 3)
	brain.reset(true)
	_think(brain, _info(5.0, true), 1.0)
	var hurt := {"health_ratio": 0.2}
	check(_think(brain, _info(1.5, true, hurt), 0.5) == ["retreat"], "yarali yagmaci geri cekilir")
	_think(brain, _info(1.5, true, hurt), 2.0)
	check(_think(brain, _info(1.5, true, hurt), 4.0).has("attack"), "bir kez kacar, sonra doner")

	brain = Brain.new(Types.DATA["brute"], 4)
	brain.reset(true)
	var last := ""
	var doubled := false
	var smashes := 0
	for i in 40:
		var order: Dictionary = brain._attack()
		doubled = doubled or (order["move"] == "smash" and last == "smash")
		smashes += int(order["move"] == "smash")
		last = order["move"]
	check(smashes > 0 and not doubled, "cellat agir darbeyi art arda vurmaz")


func _test_paths() -> void:
	var circles := Kit.obstacles(false)
	var nav := NavGrid.new(Kit.obstacles(true), circles)
	var from := Vector3(0, 0, -10.0)
	var goal := Vector3(0, 0, -5.0)
	check(not nav.can_walk(from, goal) and not nav.can_see(from, goal), "sutun yolu ve gorusu kesiyor")
	var at := from
	var nearest := INF
	for i in 300:
		var next := nav.next_point(at, goal)
		at = at.move_toward(next, 0.1)
		nearest = minf(nearest, Vector2(at.x, at.z + 7.5).length())
		if at.distance_to(goal) < 0.2:
			break
	check(at.distance_to(goal) < 0.2 and nearest > 0.9, "sutunun cevresinden dolasiyor")


func _test_waves() -> void:
	var clear := true
	for wave: Array in Encounter.WAVES:
		for entry: Array in wave:
			var at := Vector2(entry[1], entry[2])
			clear = clear and maxf(absf(at.x), absf(at.y)) < 14.5
			for circle in Kit.obstacles(true):
				clear = clear and at.distance_to(Vector2(circle.x, circle.y)) > circle.z + 0.6
	check(clear, "dusmanlar engellerin icinde dogmuyor")
	var calm := true
	for entry: Array in Encounter.WAVES[0]:
		# Devriye payıyla birlikte başlangıçta oyuncuyu göremeyecek kadar uzakta.
		calm = calm and Vector2(entry[1], entry[2]).length() > float(Types.DATA[entry[0]]["sight"]) + 2.5
	check(calm, "ilk dalga basta oyuncuyu gormuyor")


func _test_quick_reactions() -> void:
	var fighter := Fighter.new()
	fighter.request_attack("heavy")
	_advance(fighter, 0.1)
	fighter.set_block(true)
	check(fighter.state == &"block", "blok saldiriyi hemen keser")
	check(fighter.receive(20.0, true) == "parried", "saldirirken basilan blok karsi savunma verebilir")
	fighter.set_block(false)
	_advance(fighter, 0.6)
	fighter.set_block(true)
	_advance(fighter, 0.1)
	fighter.request_attack("light")
	fighter.set_block(true)
	check(fighter.state == &"attack", "blok basiliyken saldiri yapilabilir")

	fighter = Fighter.new()
	fighter.request_attack("light")
	_advance(fighter, 0.42)
	fighter.cancel_for_movement()
	check(fighter.state == &"free", "vurustan hemen sonra kacilabilir")
	_advance(fighter, 0.2)
	fighter.request_attack("light")
	check(fighter.move == "light2", "kacarken kombo hatirlanir")
	_advance(fighter, 0.5)
	fighter.cancel_for_movement()
	_advance(fighter, 0.7)
	fighter.request_attack("light")
	check(fighter.move == "light1", "uzun sure sonra kombo bastan")

	fighter = Fighter.new()
	fighter.hurt_time = Rules.PLAYER_HURT_TIME
	fighter.receive(10.0, true)
	fighter.request_dodge()
	check(fighter.state == &"hurt", "darbe sirasinda yuvarlanma bekler")
	_advance(fighter, Rules.PLAYER_HURT_TIME + 0.05)
	check(fighter.state == &"dodge", "toparlaninca yuvarlanir")


func _test_skills() -> void:
	var complete := true
	for class_id: String in Classes.DATA:
		for id: String in Classes.DATA[class_id]["skills"]:
			complete = complete and Skills.DATA.has(id) and Rules.MOVES.has(id)
	check(complete, "her sinif yeteneginin tanimi ve hareketi var")

	var fighter := Fighter.new()
	fighter.request_skill("ember")
	check(fighter.state == &"attack" and fighter.move == "ember" and fighter.stamina == 80.0, "yetenek basliyor")
	check(is_equal_approx(fighter.cooldown_left("ember"), 6.0), "bekleme suresi basliyor")
	_advance(fighter, 1.2)
	fighter.request_skill("ember")
	check(fighter.state == &"free", "beklemedeki yetenek tekrar kullanilamaz")
	_advance(fighter, 5.0)
	fighter.request_skill("ember")
	check(fighter.move == "ember" and fighter.state == &"attack", "bekleme bitince yeniden")

	fighter = Fighter.new()
	fighter.request_attack("light")
	fighter.request_skill("frost")
	check(fighter.move == "light1" and fighter.cooldown_left("frost") == 0.0, "vurus bitmeden yetenek araya girmez")
	_advance(fighter, 0.4)
	check(fighter.move == "frost", "vurustan sonra bekleyen yetenek calisir")

	var foe := Fighter.new(100.0)
	foe.apply_status("burn")
	var total := 0.0
	for i in 240:
		foe.update(1.0 / 60.0)
		total += foe.burn_damage
		foe.burn_damage = 0.0
	check(is_equal_approx(total, 18.0) and is_equal_approx(foe.health, 82.0), "yanma uc saniyede 18 hasar")
	foe.apply_status("shock")
	foe.receive(10.0, false)
	check(foe.health == 69.0, "carpilan daha cok hasar alir")
	foe = Fighter.new(100.0)
	foe.start_move("claw")
	foe.apply_status("chill")
	_advance(foe, 1.0)
	check(is_equal_approx(foe.time, 0.5) and foe.speed_factor() == 0.5, "buz eylemleri yavaslatir")
	_advance(foe, 3.0)
	check(foe.speed_factor() == 1.0, "yavaslama geciyor")
	foe = Fighter.new(2.0)
	foe.respawns = false
	foe.apply_status("burn")
	_advance(foe, 1.0)
	check(foe.state == &"dead", "yanarak olunur")
	foe.revive()
	check(foe.burn_left == 0.0, "dirilince etkiler silinir")
