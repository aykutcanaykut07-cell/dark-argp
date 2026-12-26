extends SceneTree
## Çalıştırma: godot --headless --path . -s tests/run_tests.gd

const SaveStore := preload("res://scripts/core/save_store.gd")
const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const SettingsScript := preload("res://scripts/core/settings.gd")
const PATH := "user://test_save.json"

var checks := 0
var failures := 0


func _initialize() -> void:
	_test_save()
	_test_settings()
	_test_profiles()
	_test_perf()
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


func _test_perf() -> void:
	var monitor := PerfMonitor.new()
	for i in 99:
		monitor.add_frame(0.02)
	monitor.add_frame(0.1)
	check(absf(monitor.average_fps() - 100.0 / 2.08) < 0.1, "ortalama FPS")
	check(absf(monitor.low_fps() - 10.0) < 0.1, "en yavas yuzde bir")
