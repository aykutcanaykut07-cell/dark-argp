extends SceneTree
## Çalıştırma: godot --headless --path . -s tests/run_tests.gd

const SaveStore := preload("res://scripts/core/save_store.gd")
const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const SettingsScript := preload("res://scripts/core/settings.gd")
const Player := preload("res://scripts/game/player.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Fighter := preload("res://scripts/combat/fighter.gd")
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
