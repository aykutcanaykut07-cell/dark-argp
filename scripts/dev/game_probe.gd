extends Node
## Otomatik denetim: gerçek dokunma olaylarıyla karakteri yürütür.
## --smoke-game davranışı doğrular, --shot ekran görüntüsü alır.

const Classes := preload("res://scripts/combat/classes.gd")
const ControlEditor := preload("res://scripts/ui/control_editor.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const Progression := preload("res://scripts/combat/progression.gd")

var game: Node3D
var _failures := 0


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--shot"):
		_take_shots.call_deferred()
	elif arguments.has("--smoke-battle"):
		_run_battle.call_deferred()
	elif arguments.has("--shot-battle"):
		_take_battle_shots.call_deferred()
	elif arguments.has("--smoke-class"):
		_run_class.call_deferred()
	elif arguments.has("--shot-class"):
		_take_class_shots.call_deferred()
	else:
		_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	get_viewport().push_input(event, true)


func _stick_start() -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	return Vector2(screen.x * 0.2, screen.y * 0.7)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("BASARISIZ: " + label)


func _run() -> void:
	var player: CharacterBody3D = game.player
	await _wait(20)
	_check(player.gait_name == "Idle" and player.current_clip().begins_with("Idle"), "baslangicta bekleme animasyonu")

	var start := player.position
	var origin := _stick_start()
	_touch(0, origin, true)
	# Bu yön iki sütunun arasından duvara gider.
	_drag(0, origin + Vector2(77, -185))
	await _wait(60)
	print("Yuruyus: %.2f m, klip %s" % [player.position.distance_to(start), player.current_clip()])
	_check(player.position.distance_to(start) > 2.0, "joystick ile ilerleme")
	_check(player.gait_name == "Jog_Fwd", "kosu animasyonu")

	# İkinci parmak joystick basılıyken koşma düğmesine dokunur.
	var button: Vector2 = game.touch.sprint_center()
	_touch(1, button, true)
	_touch(1, button, false)
	await _wait(30)
	_check(game.touch.sprint and player.gait_name == "Sprint", "iki parmakla hizli kosu")

	await _wait(600)
	print("Duvara dayandi: %s" % player.position)
	_check(absf(player.position.x) < 15.0 and absf(player.position.z) < 15.0, "duvar carpismasi")

	_touch(0, origin, false)
	await _wait(40)
	_check(player.velocity.length() < 0.05 and player.gait_name == "Idle", "birakinca durma")

	var before: float = game.camera.distance
	_touch(2, Vector2(origin.x * 3.5, origin.y * 0.5), true)
	_touch(3, Vector2(origin.x * 4.0, origin.y * 0.5), true)
	_drag(3, Vector2(origin.x * 4.4, origin.y * 0.5))
	_touch(2, Vector2.ZERO, false)
	_touch(3, Vector2.ZERO, false)
	_check(game.camera.distance < before, "iki parmakla yakinlastirma")

	await _run_combat()
	await _run_moving_attack()
	await _run_editor()

	if _failures == 0:
		print("GAME SMOKE OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


## Joystick'i rakipten uzağa iten parmak konumu.
func _away_from(origin: Vector2, foe: Node3D) -> Vector2:
	var player: CharacterBody3D = game.player
	var away := (player.global_position - foe.global_position).rotated(Vector3.UP, -player.camera_yaw)
	return origin + Vector2(away.x, away.z).normalized() * 110.0


func _tap(kind: String, finger: int = 4) -> void:
	_touch(finger, game.touch.button_center(kind), true)
	_touch(finger, game.touch.button_center(kind), false)


## Oyuncuyu hedefin önüne koyar; hedef kendiliğinden saldırmaz.
func _face_off() -> void:
	var player: CharacterBody3D = game.player
	var dummy: CharacterBody3D = game.dummy
	dummy.passive = true
	player.position = dummy.position + Vector3(-1.3, 0, 1.3)
	player.velocity = Vector3.ZERO
	await _wait(30)


func _run_combat() -> void:
	var player: CharacterBody3D = game.player
	var dummy: CharacterBody3D = game.dummy
	var director: Node3D = game.director
	if game.touch.sprint:
		_tap_sprint()
	await _face_off()
	var effects: int = director.fx.get_child_count()

	var full: float = dummy.fighter.health
	_tap("light")
	await _wait(30)
	_check(director.hits == 1 and dummy.fighter.health < full, "dokunmatik hafif saldiri hasar veriyor")
	_tap("light")
	await _wait(36)
	_check(player.fighter.move == "light2" or director.hits == 2, "kombo ikinci vurus")
	_tap("light")
	await _wait(100)
	_check(director.hits == 3, "uc vuruslu kombo")

	full = dummy.fighter.health
	_tap("heavy")
	await _wait(110)
	_check(director.hits == 4 and full - dummy.fighter.health >= 25.0, "agir saldiri")

	var from: Vector3 = player.position
	_tap("dodge")
	await _wait(60)
	print("Yuvarlanma: %.2f m" % player.position.distance_to(from))
	_check(player.position.distance_to(from) > 2.5, "dokunmatik yuvarlanma")

	# Saldırı sürerken Blok'a basmak ve Saldır'dan Blok'a kaydırmak.
	await _face_off()
	_tap("heavy")
	await _wait(8)
	_check(player.fighter.state == &"attack", "agir saldiri suruyor")
	_touch(5, game.touch.button_center("block"), true)
	await _wait(3)
	_check(player.fighter.state == &"block", "saldirirken blok")
	_touch(5, game.touch.button_center("block"), false)
	await _wait(40)
	_touch(6, game.touch.button_center("light"), true)
	await _wait(8)
	_check(player.fighter.state == &"attack", "basili saldiri suruyor")
	_drag(6, game.touch.button_center("block"))
	await _wait(3)
	_check(player.fighter.state == &"block", "kaydirarak blok")
	_touch(6, game.touch.button_center("block"), false)
	await _wait(40)
	_check(player.fighter.state == &"free", "parmak kalkinca serbest")

	# Vur-kaç: vuruş indikten sonra joystick hemen uzaklaştırır.
	await _face_off()
	_tap("light")
	await _wait(32)
	var origin := _stick_start()
	_touch(0, origin, true)
	_drag(0, origin + Vector2(-110, 40))
	await _wait(10)
	_check(player.fighter.state == &"free" and player.velocity.length() > 1.5, "vurustan sonra kacis")
	_touch(0, origin, false)
	await _wait(40)

	await _face_off()
	_touch(5, game.touch.button_center("block"), true)
	await _wait(40)
	_check(player.fighter.state == &"block", "blok tutuluyor")
	var health: float = player.fighter.health
	dummy.fighter.start_move("dummy")
	await _wait(70)
	_check(director.blocked == 1 and health - player.fighter.health < 8.0, "hedefin vurusu bloklaniyor")
	_touch(5, game.touch.button_center("block"), false)
	await _wait(100)

	# Vuruştan hemen önce blok: karşı savunma, ardından karşı saldırı.
	dummy.fighter.start_move("dummy")
	await _wait(31)
	_touch(5, game.touch.button_center("block"), true)
	await _wait(15)
	_check(director.parried == 1, "zamaninda blok karsi savunma")
	_touch(5, game.touch.button_center("block"), false)
	await _wait(3)
	_tap("light")
	await _wait(2)
	_check(player.fighter.move == "counter", "karsi saldiri basliyor")
	await _wait(100)
	_check(director.crits >= 1, "karsi saldiri kritik")

	await _face_off()
	player.fighter.health = 5.0
	dummy.fighter.start_move("dummy")
	await _wait(80)
	_check(player.fighter.state == &"dead", "oyuncu yenilebiliyor")
	await _wait(220)
	_check(player.fighter.state == &"free" and player.fighter.health == 100.0, "yeniden dogus")
	_check(player.position.distance_to(player.spawn) < 0.5 and player.gait_name == "Idle", "baslangic noktasinda bekliyor")
	await _face_off()
	dummy.fighter.health = 5.0
	_tap("light")
	await _wait(30)
	_check(dummy.fighter.state == &"dead", "hedef yikilabiliyor")
	await _wait(230)
	_check(dummy.fighter.state == &"free" and dummy.fighter.health == dummy.fighter.max_health, "hedef yeniden kalkiyor")
	_check(director.fx.get_child_count() == effects, "efektler yeniden kullaniliyor")
	print(director.summary())
	print(game._report())


## Hareket ve saldırı aynı anda: yüz hedefte kalır, bacaklar yürür.
func _run_moving_attack() -> void:
	var player: CharacterBody3D = game.player
	var dummy: CharacterBody3D = game.dummy
	await _face_off()
	var from: Vector3 = player.position
	var origin := _stick_start()
	_touch(0, origin, true)
	# Geri geri çekilme: yüz hedefte, adımlar geriye.
	_drag(0, _away_from(origin, dummy))
	await _wait(3)
	_touch(6, game.touch.button_center("light"), true)
	await _wait(20)
	var flat := Vector2(player.velocity.x, player.velocity.z).length()
	print("Saldirirken yurume: %.2f m/sn, bacak agirligi %.2f" % [flat, player.legs_weight()])
	_check(player.fighter.state == &"attack" and flat > 1.5, "saldirirken yuruyor")
	_check(player.legs_weight() > 0.5, "bacaklar yuruyus klibinde")
	var to := dummy.global_position - player.global_position
	_check(absf(angle_difference(player.facing(), atan2(to.x, to.z))) < 0.5, "yururken yuzu hedefte")
	_check(player.position.distance_to(from) > 0.4, "saldirirken yer degistiriyor")
	_touch(6, game.touch.button_center("light"), false)
	_touch(0, origin, false)
	await _wait(90)
	_check(player.fighter.state == &"free" and player.legs_weight() == 0.0, "saldiri bitince bacak karisimi kapanir")


## Kontrol düzeni ekranı: taşıma, boyut, yetenek yuvası ve kayıt.
func _run_editor() -> void:
	game.touch.set_process_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 5
	game.add_child(layer)
	var editor := ControlEditor.new()
	layer.add_child(editor)
	await _wait(3)
	var controls: Control = editor.controls
	var start: Vector2 = controls.button_center("dodge")
	_touch(0, start, true)
	_drag(0, start + Vector2(-90, -60))
	_touch(0, start + Vector2(-90, -60), false)
	_check(controls.selected == "dodge" and controls.button_center("dodge").distance_to(start + Vector2(-90, -60)) < 1.0, "dugme tasiniyor")
	var radius: float = controls._radius("dodge")
	editor._resize(1)
	_check(controls._radius("dodge") > radius, "dugme buyuyor")
	var first: String = controls.skills[0]
	_touch(0, controls.button_center("skill1"), true)
	_touch(0, controls.button_center("skill1"), false)
	editor._swap_skill()
	_check(controls.skills[1] == first and controls.skills[0] != first, "yetenek yuvasi degisiyor")
	editor._reset()
	_check(controls.layout.is_empty() and controls.skills[0] == first, "varsayilana donus")
	# "Bitti" düzeni diske yazar; yeniden okununca aynısı gelir.
	var kept: Dictionary = Settings.values.duplicate(true)
	controls.selected = "light"
	editor._resize(1)
	controls.selected = "skill1"
	editor._swap_skill()
	editor.close()
	var stored: Dictionary = Settings.sanitize(SaveStore.new("user://settings.json").load_data(Settings.DEFAULTS))
	_check(is_equal_approx(stored["controls"]["light"][2], 1.1), "boyut diske yaziliyor")
	_check(stored["slots"][game.player.class_id] == [1, 0, 2], "yetenek sirasi diske yaziliyor")
	Settings.set_value("controls", kept["controls"])
	Settings.set_value("slots", kept["slots"])
	layer.queue_free()
	await _wait(2)
	game.touch.set_process_input(true)


func _tap_sprint() -> void:
	var button: Vector2 = game.touch.sprint_center()
	_touch(1, button, true)
	_touch(1, button, false)


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder := OS.get_environment("SHOT_DIR")
	var path := (folder if not folder.is_empty() else "user://").path_join(file_name)
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s %s" % [path, error_string(error)])


func _take_shots() -> void:
	await _wait(60)
	await _save("oyun-bekleme.png")
	var origin := _stick_start()
	_touch(0, origin, true)
	_drag(0, origin + Vector2(70, -90))
	await _wait(45)
	await _save("oyun-kosu.png")
	_touch(0, origin, false)
	game.camera.distance = 5.5
	await _wait(90)
	await _save("oyun-yakin.png")
	var editor_layer := CanvasLayer.new()
	editor_layer.layer = 5
	game.add_child(editor_layer)
	editor_layer.add_child(ControlEditor.new())
	await _wait(5)
	await _save("kontrol-duzeni.png")
	editor_layer.queue_free()
	await _wait(2)
	# Karakter kameraya dönük: model ve kıyafet denetimi.
	game.player.get_child(1).rotation.y = game.camera.yaw
	game.camera.distance = 5.5
	game.camera.snap()
	await _wait(30)
	await _save("oyun-karakter.png")
	# Uzak duvar ve sütun meşalesi: çevre görünümü denetimi.
	for view in [["oyun-duvar.png", Vector3(-10.5, 0, -10.5), 11.0], ["oyun-sutun.png", Vector3(-3.6, 0, -3.6), 9.0], ["oyun-sancak.png", Vector3(-10.0, 0, 4.0), 11.0]]:
		game.player.position = view[1]
		game.camera.distance = view[2]
		game.camera.snap()
		await _wait(60)
		await _save(view[0])
	await _take_combat_shots()
	get_tree().quit()


func _take_combat_shots() -> void:
	game.camera.distance = 6.5
	await _face_off()
	game.camera.snap()
	await _wait(60)
	await _save("savas-bekleme.png")
	_tap("light")
	await _wait(15)
	await _save("savas-hafif.png")
	await _wait(90)
	await _face_off()
	var origin := _stick_start()
	_touch(0, origin, true)
	_drag(0, _away_from(origin, game.dummy))
	await _wait(3)
	_touch(6, game.touch.button_center("light"), true)
	await _wait(18)
	await _save("savas-yururken.png")
	_touch(6, game.touch.button_center("light"), false)
	_touch(0, origin, false)
	await _wait(90)
	await _face_off()
	_touch(5, game.touch.button_center("skill2"), true)
	_drag(5, game.touch.button_center("skill2") + Vector2(-20, -70))
	await _wait(6)
	await _save("savas-nisan.png")
	_touch(5, game.touch.button_center("skill2"), false)
	await _wait(90)
	_tap("heavy")
	await _wait(30)
	await _save("savas-agir.png")
	await _wait(120)
	game.dummy.fighter.start_move("dummy")
	await _wait(20)
	await _save("savas-uyari.png")
	_touch(5, game.touch.button_center("block"), true)
	await _wait(40)
	await _save("savas-blok.png")
	_touch(5, game.touch.button_center("block"), false)
	await _wait(90)
	_tap("dodge")
	await _wait(14)
	await _save("savas-yuvarlanma.png")


## Dalgadaki bir türün ilk düşmanı.
func _foe(kind: String) -> CharacterBody3D:
	for enemy: CharacterBody3D in game.encounter.current():
		if enemy.kind == kind and enemy.alive():
			return enemy
	return null


## Verilenler dışındakiler köşelere çekilip dondurulur.
func _park(keep: Array) -> void:
	var corners := [Vector3(12.5, 0, 12.5), Vector3(-12.5, 0, 12.5), Vector3(12.5, 0, -12.0), Vector3(-12.0, 0, -12.0)]
	var index := 0
	for enemy: CharacterBody3D in game.encounter.current():
		if enemy.alive() and not keep.has(enemy):
			enemy.passive = true
			enemy.position = corners[index % corners.size()]
			enemy.velocity = Vector3.ZERO
			index += 1


func _place_player(at: Vector3) -> void:
	game.player.position = at
	game.player.velocity = Vector3.ZERO
	game.player.fighter.revive()


func _kill_wave() -> void:
	for enemy: CharacterBody3D in game.encounter.current():
		enemy.fighter.receive(999.0, false)


func _wake_all() -> void:
	for enemy: CharacterBody3D in game.encounter.enemies:
		enemy.passive = false


func _wait_until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _run_battle() -> void:
	var player: CharacterBody3D = game.player
	var encounter: Node3D = game.encounter
	var director: Node3D = game.director
	await _wait(120)
	_check(encounter.wave == 0 and encounter.alive_count() == 4, "ilk dalga dort dusman")
	_check(encounter.current().all(func(enemy: CharacterBody3D) -> bool: return not enemy.brain.aware), "basta fark edilmedik")
	for enemy: CharacterBody3D in encounter.current():
		var names: Array = enemy.find_children("*", "MeshInstance3D", true, false).map(func(node: Node) -> String: return node.name)
		_check(names.has("head") and names.has(enemy.data["mesh"]) and names.size() == (2 if enemy.data["weapon"] == "" else 3), "dusman kiyafeti: " + enemy.kind)

	# Yaklaşınca fark eder, gelir ve vurur.
	var husk := _foe("husk")
	_place_player(husk.position + (-husk.position).normalized() * 3.0)
	var health: float = player.fighter.health
	_check(await _wait_until(func() -> bool: return husk.brain.aware, 60), "yaklasinca fark ediyor")
	_check(await _wait_until(func() -> bool: return director.taken >= 1, 420), "yaklasip vuruyor")
	_check(player.fighter.health < health, "dusman hasar veriyor")

	# Tek savuruş iki düşmana değer; öldürme sayılır.
	var others: Array = encounter.current().filter(func(enemy: CharacterBody3D) -> bool: return enemy.kind == "husk")
	_park([others[0], others[1]])
	_place_player(Vector3(0, 0, 2.0))
	for i in 2:
		others[i].passive = true
		others[i].fighter.revive()
		others[i].velocity = Vector3.ZERO
		others[i].position = Vector3(-0.55 + i * 1.1, 0, 0.6)
	await _wait(20)
	var hits: int = director.hits
	others[0].fighter.health = 5.0
	# Kritik vuruş ikinciyi de öldürüp sayacı rastgele bozmasın.
	others[1].fighter.health = 200.0
	_tap("heavy")
	await _wait(100)
	_check(director.hits == hits + 2, "tek savurus iki dusmana")
	_check(director.kills == 1 and not others[0].alive(), "dusman oluyor")
	_check(await _wait_until(func() -> bool: return not others[0].active, 300), "olen sahadan kalkiyor")

	# Sütunun arkasındaki düşman çevresinden dolaşır.
	var walker: CharacterBody3D = others[1]
	_park([walker])
	_place_player(Vector3(0, 0, -5.0))
	walker.passive = false
	walker.activate(Vector3(0, 0, -10.0), true)
	var nearest := INF
	for i in 480:
		await get_tree().physics_frame
		nearest = minf(nearest, Vector2(walker.position.x, walker.position.z + 7.5).length())
		player.fighter.health = 100.0
		if walker.position.distance_to(player.position) < 1.8:
			break
	print("Sutun dolasma: kalan %.2f m, sutuna en yakin %.2f m" % [walker.position.distance_to(player.position), nearest])
	_check(walker.position.distance_to(player.position) < 2.0 and nearest > 0.9, "sutunun cevresinden geliyor")

	health = 50.0
	player.fighter.health = health
	_kill_wave()
	await _wait(3)
	_check(player.fighter.health == 90.0, "dalga bitince can yenilenir")
	_wake_all()
	_check(await _wait_until(func() -> bool: return encounter.wave == 1, 240) and encounter.alive_count() == 4, "ikinci dalga geliyor")

	# Tarikatçı: ateş topu vurur, zamanında blokla geri döner.
	var cultist := _foe("cultist")
	_park([cultist])
	_place_player(Vector3(0, 0, 4.0))
	cultist.position = Vector3(0, 0, -3.0)
	var taken: int = director.taken
	_check(await _wait_until(func() -> bool: return not director.projectiles.active_shots().is_empty(), 420), "ates topu firlatiliyor")
	_check(await _wait_until(func() -> bool: return director.taken > taken, 180), "ates topu vuruyor")
	player.fighter.health = 100.0
	_check(await _wait_until(func() -> bool: return not director.projectiles.active_shots().is_empty(), 420), "ikinci ates topu")
	var close := func() -> bool:
		for shot: Dictionary in director.projectiles.active_shots():
			var at: Vector3 = shot["position"]
			if Vector2(at.x - player.position.x, at.z - player.position.z).length() < 1.7:
				return true
		return false
	_check(await _wait_until(close, 180), "ates topu yaklasiyor")
	var parried: int = director.parried
	var full: float = cultist.fighter.health
	_touch(5, game.touch.button_center("block"), true)
	await _wait(12)
	_touch(5, game.touch.button_center("block"), false)
	cultist.passive = true
	_check(director.parried == parried + 1, "ates topu karsi savunma")
	_check(await _wait_until(func() -> bool: return cultist.fighter.health < full, 150), "ates topu buyucuye geri donuyor")

	_kill_wave()
	_wake_all()
	_check(await _wait_until(func() -> bool: return encounter.wave == 2, 260) and encounter.alive_count() == 4, "ucuncu dalga")

	# Cellat: ağır darbe bloktan geçer.
	var brute := _foe("brute")
	_park([brute])
	brute.passive = true
	_place_player(Vector3(0, 0, 3.0))
	brute.position = Vector3(0, 0, 1.0)
	brute.velocity = Vector3.ZERO
	await _wait(20)
	_touch(5, game.touch.button_center("block"), true)
	await _wait(30)
	var blocked: int = director.blocked
	health = player.fighter.health
	brute.fighter.start_move("smash")
	await _wait(10)
	_check(brute._warning.visible and brute._warning.text == "!!", "bloklanamaz uyarisi")
	await _wait(80)
	# Hasar yüzde 10 oynar; blok olsaydı beşte birine inerdi.
	_check(director.blocked == blocked and health - player.fighter.health >= 32.0, "agir darbe bloktan geciyor")
	_touch(5, game.touch.button_center("block"), false)

	# Savaşçı yetenekleri: ateş, buz, şimşek.
	await _test_skills()

	# Yenilince aynı dalga tazelenir.
	await _wait(120)
	_place_player(Vector3(0, 0, 3.0))
	player.fighter.health = 1.0
	brute.position = Vector3(0, 0, 1.0)
	brute.fighter.health = 10.0
	brute.fighter.start_move("cleave")
	_check(await _wait_until(func() -> bool: return player.fighter.state == &"dead", 120), "cellat yeniyor")
	_check(await _wait_until(func() -> bool: return player.fighter.state != &"dead", 300), "yeniden dogus")
	await _wait(5)
	_check(encounter.wave == 2 and encounter.alive_count() == 4, "ayni dalga yeniden")
	_check(_foe("brute").fighter.health == 230.0 and player.position.distance_to(player.spawn) < 0.5, "dalga tazelenmis")

	_wake_all()
	_kill_wave()
	await _wait(5)
	_check(encounter.message == "ZAFER", "son dalga sonrasi zafer")
	_check(await _wait_until(func() -> bool: return encounter.wave == 0 and encounter.alive_count() == 4, 660), "bastan basliyor")

	# Ekran kartı ölçümü düğmesi: savaş durur, bitince sürer ve rapora yazılır.
	var spot: Vector3 = encounter.current()[0].position
	var limit := Engine.max_fps
	game._start_breakdown()
	await _wait(120)
	_check(encounter.current()[0].position == spot, "olcumde savas duruyor")
	_check(await _wait_until(func() -> bool: return not game._breakdown_lines.is_empty(), 2400), "olcum bitiyor")
	_check(Engine.max_fps == limit and game._report().contains("Ekran kartı dökümü"), "olcum sonucu raporda")
	await _run_progression()
	print(director.summary())
	print(game._report())
	if _failures == 0:
		print("BATTLE SMOKE OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


## Tek vuruşluk canı kalan düşman oyuncunun önüne konup öldürülür.
func _slay(enemy: CharacterBody3D) -> void:
	_park([enemy])
	_place_player(Vector3(0, 0, 2.0))
	enemy.passive = true
	enemy.fighter.health = 1.0
	enemy.position = game.player.position + Vector3(0, 0, -1.4)
	await _wait(10)
	_tap("light")
	await _wait(60)


## Karakter ekranının üç sayfası, örnek bir 8. seviye karakterle (diske yazılmaz).
func _take_panel_shots() -> void:
	var player: CharacterBody3D = game.player
	var sample: Dictionary = Progression.new_character(player.class_id)
	sample.merge({"level": 8, "xp": 120, "str": 9, "dex": 3, "int": 2, "passives": ["str2", "str4", "dex0"]}, true)
	sample["skills"]["ember"] = 3
	player.character = sample
	game._open_character()
	var pages := ["karakter-nitelik.png", "karakter-yetenek.png", "karakter-agac.png"]
	for i in pages.size():
		game._panel.show_page(i)
		await _wait(8)
		if i == 2:
			game._panel.tree.selected = "str5"
			game._panel.tree.picked.emit("str5")
			await _wait(3)
		await _save(pages[i])
	game._panel.close()
	await _wait(3)


## Öldürme deneyim verir, seviye atlatır; karakter ekranında puan dağıtılır ve diske yazılır.
func _run_progression() -> void:
	var player: CharacterBody3D = game.player
	var id: String = player.class_id
	var kept: Dictionary = Progression.load_character(id)
	player.character = Progression.new_character(id)
	player.apply_character()
	game.encounter.start_wave(0, false)
	var husks: Array = game.encounter.current().filter(func(enemy: CharacterBody3D) -> bool: return enemy.kind == "husk")
	await _slay(husks[0])
	_check(player.character["xp"] == Progression.XP["husk"], "oldurme deneyim veriyor")
	player.character["xp"] = Progression.need(1) - 1
	await _slay(husks[1])
	_check(player.character["level"] == 2 and game._hud._note_left > 0.0, "seviye atlaniyor")
	_check(Progression.load_character(id)["level"] == 2, "seviye diske yaziliyor")
	_check(game._character_button.text == "Karakter (5)", "dugmede bos puan")
	var spot: Vector3 = player.position
	game._open_character()
	await _wait(5)
	var panel: Control = game._panel
	_check(player.process_mode == Node.PROCESS_MODE_DISABLED, "karakter ekraninda savas duruyor")
	_touch(0, _stick_start(), true)
	_drag(0, _stick_start() + Vector2(0, -100))
	await _wait(20)
	_touch(0, _stick_start(), false)
	_check(player.position == spot, "ekran acikken joystick calismiyor")
	panel.spend("str", 5)
	panel.raise("ember")
	panel.show_page(2)
	await _wait(5)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = panel.tree.global_position + panel.tree.spot("str2")
	get_viewport().push_input(click, true)
	await _wait(3)
	_check(panel.tree.selected == "str2", "agactan dugum seciliyor")
	click.pressed = false
	get_viewport().push_input(click, true)
	panel.take()
	panel.close()
	await _wait(5)
	_check(game._panel == null and player.process_mode == Node.PROCESS_MODE_INHERIT, "ekran kapaninca savas suruyor")
	_check(player.fighter.max_health == 112.0 and is_equal_approx(player.damage_factor("light1"), 1.14), "puanlar savasa yansiyor")
	var stored: Dictionary = Progression.load_character(id)
	_check(stored["str"] == 3 and stored["skills"]["ember"] == 2 and stored["passives"] == ["str2"], "dagitim diske yaziliyor")
	print("Gelisim: seviye %d, can %d, hafif vurus x%.2f" % [stored["level"], player.fighter.max_health, player.damage_factor("light1")])
	Progression.save_character(id, kept)
	player.character = kept
	player.apply_character()


## Üçüncü dalgada, iki sürüklenen üzerinde.
func _test_skills() -> void:
	var player: CharacterBody3D = game.player
	var encounter: Node3D = game.encounter
	var director: Node3D = game.director
	var husks: Array = encounter.current().filter(func(enemy: CharacterBody3D) -> bool: return enemy.kind == "husk")
	var first: CharacterBody3D = husks[0]
	var second: CharacterBody3D = husks[1]
	var setup := func(a: Vector3, b: Vector3) -> void:
		_park([first, second])
		_place_player(Vector3(0, 0, 2.0))
		game.touch.release_all()
		for pair: Array in [[first, a], [second, b]]:
			pair[0].passive = true
			pair[0].fighter.revive()
			pair[0].fighter.health = 200.0
			pair[0].fighter.max_health = 200.0
			pair[0].velocity = Vector3.ZERO
			pair[0].position = player.position + pair[1]

	# Kor Girdabı arkadakine de vurur ve yakar.
	setup.call(Vector3(0, 0, -1.8), Vector3(1.8, 0, 0))
	await _wait(20)
	var used: int = director.skills_used
	_tap("skill1")
	await _wait(45)
	_check(director.skills_used == used + 1 and first.fighter.health < 200.0 and second.fighter.health < 200.0, "kor girdabi cevreye vurur")
	_check(first.fighter.burn_left > 0.0, "yanma birakir")
	_check(player.fighter.cooldown_left("ember") > 4.0, "dugme bekleme suresine girer")
	var after: float = first.fighter.health
	await _wait(120)
	_check(first.fighter.health < after, "yanma can eksiltir")

	# Buz Yarığı uzağa gider ve yavaşlatır; arkadaki etkilenmez.
	# Yetenek en yakına döner: öndeki arkadakinden yakın olmalı.
	setup.call(Vector3(0, 0, -3.8), Vector3(0, 0, 4.6))
	await _wait(20)
	_tap("skill2")
	await _wait(55)
	_check(first.fighter.health < 200.0 and second.fighter.health == 200.0, "buz yarigi yalniz one vurur")
	_check(first.fighter.chill_left > 0.0 and first.fighter.speed_factor() < 1.0, "buz yavaslatir")

	# Şimşek Atılışı düşmanların içinden geçer.
	setup.call(Vector3(0, 0, -1.6), Vector3(0, 0, -2.8))
	await _wait(20)
	var from: Vector3 = player.position
	_tap("skill3")
	await _wait(50)
	print("Atilma: %.2f m" % player.position.distance_to(from))
	_check(player.position.distance_to(from) > 3.5, "simsek atilisi ileri tasir")
	_check(first.fighter.health < 200.0 and second.fighter.health < 200.0, "yoldakilerin hepsine vurur")
	_check(first.fighter.shock_left > 0.0, "carpilma birakir")
	_check(not first._meshes_overlay().is_empty(), "etki dusmanin ustunde gorunur")
	await _wait(60)


func _take_battle_shots() -> void:
	var player: CharacterBody3D = game.player
	var encounter: Node3D = game.encounter
	await _wait(60)
	await _save("dalga-baslangic.png")
	# Dört tür yan yana, kameraya dönük: model denetimi.
	encounter.start_wave(2, false)
	var line: Array = [_foe("husk"), _foe("cultist"), _foe("brute")]
	_park(line)
	encounter.enemies[3].activate(Vector3.ZERO, false)
	line.append(encounter.enemies[3])
	_place_player(Vector3(0, 0, 0))
	for i in line.size():
		var enemy: CharacterBody3D = line[i]
		enemy.passive = true
		enemy.velocity = Vector3.ZERO
		# Oyuncunun iki yanında, ekranda yan yana.
		var side: float = [-4.0, -2.0, 2.0, 4.0][i]
		enemy.position = Vector3(side, 0, 0).rotated(Vector3.UP, game.camera.yaw)
		enemy._visual.rotation.y = game.camera.yaw
	game.camera.distance = 8.0
	game.camera.snap()
	await _wait(40)
	await _save("dusman-turleri.png")

	encounter.start_wave(0, true)
	_wake_all()
	_place_player(Vector3(0, 0, 0))
	game.camera.distance = 9.0
	game.camera.snap()
	for i in 4:
		var enemy: CharacterBody3D = encounter.current()[i]
		enemy.position = Vector3(sin(i * 1.4), 0, cos(i * 1.4)) * 4.5
	await _wait(75)
	player.fighter.health = 100.0
	await _save("savas-kalabalik.png")
	await _wait(60)
	player.fighter.health = 100.0
	_tap("heavy")
	await _wait(30)
	await _save("savas-vurus.png")

	encounter.start_wave(1, true)
	var cultist := _foe("cultist")
	_park([cultist])
	_place_player(Vector3(0, 0, 3.0))
	cultist.position = game.player.position + Vector3(5.0, 0, -0.8).rotated(Vector3.UP, game.camera.yaw)
	await _wait_until(func() -> bool: return not game.director.projectiles.active_shots().is_empty(), 300)
	await _wait(18)
	await _save("savas-ates-topu.png")

	encounter.start_wave(2, true)
	var brute := _foe("brute")
	_park([brute])
	brute.passive = true
	_place_player(Vector3(0, 0, 2.0))
	brute.position = game.player.position + Vector3(2.2, 0, 0).rotated(Vector3.UP, game.camera.yaw)
	game.camera.distance = 7.0
	game.camera.snap()
	await _wait(30)
	brute.fighter.start_move("smash")
	await _wait(40)
	await _save("savas-cellat.png")

	# Yetenek efektleri.
	encounter.start_wave(0, true)
	var targets: Array = encounter.current()
	for shot in [["skill1", "yetenek-ates.png", 14], ["skill2", "yetenek-buz.png", 36], ["skill3", "yetenek-simsek.png", 27]]:
		_place_player(Vector3(0, 0, 2.0))
		for i in targets.size():
			var enemy: CharacterBody3D = targets[i]
			enemy.passive = true
			enemy.fighter.revive()
			enemy.fighter.health = 500.0
			enemy.fighter.max_health = 500.0
			enemy.velocity = Vector3.ZERO
			enemy.position = player.position + [Vector3(0, 0, -2.2), Vector3(-1.2, 0, -3.6), Vector3(2.2, 0, 0.3), Vector3(0.3, 0, -4.6)][i]
		game.camera.distance = 8.5
		game.camera.snap()
		await _wait(40)
		_tap(shot[0])
		await _wait(shot[2])
		await _save(shot[1])
		await _wait(90)
		if shot[0] == "skill1":
			await _save("yetenek-yanma.png")
	await _take_panel_shots()
	get_tree().quit()


## Dalganın düşmanlarını oyuncuya göre verilen yerlere dizer; kalanlar köşeye çekilir.
func _lineup(offsets: Array) -> Array:
	var player: CharacterBody3D = game.player
	var foes: Array = game.encounter.current()
	_park(foes.slice(0, offsets.size()))
	_place_player(Vector3(0, 0, 4.0))
	game.touch.release_all()
	for i in offsets.size():
		var enemy: CharacterBody3D = foes[i]
		enemy.passive = true
		enemy.fighter.revive()
		enemy.fighter.health = 300.0
		enemy.fighter.max_health = 300.0
		enemy.velocity = Vector3.ZERO
		enemy.position = player.position + offsets[i]
	await _wait(30)
	return foes


func _lost(enemy: CharacterBody3D) -> float:
	return 300.0 - enemy.fighter.health


## Büyücü ve Avcı: mermiler, yetenekler, blok ve nişan.
func _run_class() -> void:
	var player: CharacterBody3D = game.player
	var director: Node3D = game.director
	var id: String = player.class_id
	var kit: Dictionary = Classes.DATA[id]
	var mage := id == "mage"
	await _wait(30)
	_check(player.fighter.max_health == kit["health"] and player.skills() == kit["skills"], "sinif ayarlari")

	var foes: Array = await _lineup([Vector3(0, 0, -6.0)])
	var at: Vector3 = foes[0].position
	_tap("light")
	await _wait(16)
	_check(director.shots.active_count() == 1, "mermi ucuyor")
	await _wait(40)
	_check(director.hits == 1 and _lost(foes[0]) > 0.0, "hafif saldiri uzaktan vurur")
	_check(player.position.distance_to(at) > 5.0, "uzaktan saldirirken yaklasmaz")
	_touch(6, game.touch.button_center("light"), true)
	await _wait(100)
	_touch(6, game.touch.button_center("light"), false)
	await _wait(60)
	_check(director.hits >= 3, "basili tutunca seri atis")

	foes = await _lineup([Vector3(0, 0, -6.0)])
	_tap("heavy")
	await _wait(100)
	_check(_lost(foes[0]) >= 24.0, "agir saldiri")

	# Birinci yetenek: göktaşı veya bıçak yelpazesi.
	if mage:
		foes = await _lineup([Vector3(0, 0, -6.0), Vector3(1.6, 0, -6.0)])
		_tap("skill1")
		await _wait(100)
		_check(_lost(foes[0]) > 0.0 and _lost(foes[1]) > 0.0, "goktasi alana vurur")
		_check(foes[0].fighter.burn_left > 0.0, "goktasi yakar")
	else:
		foes = await _lineup([Vector3(0, 0, -4.0), Vector3(-2.0, 0, -4.0), Vector3(2.0, 0, -4.0)])
		_tap("skill1")
		await _wait(70)
		_check(foes.slice(0, 3).all(func(enemy: CharacterBody3D) -> bool: return _lost(enemy) > 0.0), "yelpaze uc dusmana")
		_check(foes.slice(0, 3).all(func(enemy: CharacterBody3D) -> bool: return _lost(enemy) < 30.0), "her dusman tek bicak yer")
	_check(player.fighter.cooldown_left(kit["skills"][0]) > 0.0, "bekleme suresi")

	# İkinci yetenek: buz halkası veya delip geçen buz bıçağı.
	foes = await _lineup([Vector3(0, 0, -2.5), Vector3(0, 0, 3.0)] if mage else [Vector3(0, 0, -4.0), Vector3(0, 0, -6.5)])
	_tap("skill2")
	await _wait(70)
	_check(_lost(foes[0]) > 0.0 and _lost(foes[1]) > 0.0, "ikinci yetenek iki dusmana")
	_check(foes[0].fighter.chill_left > 0.0, "buz yavaslatir")

	# Üçüncü yetenek: zincir şimşek veya patlayan bıçak.
	if mage:
		foes = await _lineup([Vector3(0, 0, -5.0), Vector3(3.0, 0, -6.0), Vector3(5.5, 0, -8.0)])
		_tap("skill3")
		await _wait(60)
		_check(foes.slice(0, 3).all(func(enemy: CharacterBody3D) -> bool: return _lost(enemy) > 0.0), "zincir uc dusmana sicrar")
		_check(foes[2].fighter.shock_left > 0.0, "zincir carpar")
	else:
		foes = await _lineup([Vector3(0, 0, -6.0), Vector3(1.6, 0, -6.6)])
		_tap("skill3")
		await _wait(80)
		_check(_lost(foes[0]) > 0.0 and _lost(foes[1]) > 0.0, "patlayan bicak alana vurur")
		_check(foes[0].fighter.burn_left > 0.0, "patlama yakar")

	# Düğmeden sürükleyerek nişan: atış sürüklenen yöndeki rakibe gider.
	foes = await _lineup([Vector3(-6.0, 0, -1.0), Vector3(6.0, 0, -1.0)])
	var screen := Vector3(1, 0, 0).rotated(Vector3.UP, -player.camera_yaw)
	var press: Vector2 = game.touch.button_center("heavy")
	var pulled := press + Vector2(screen.x, screen.z) * 70.0
	_touch(5, press, true)
	_drag(5, pulled)
	await _wait(6)
	_check(player.fighter.state == &"free" and player._marker.arrow.visible, "surukleme sirasinda nisan oku")
	_touch(5, pulled, false)
	await _wait(90)
	_check(_lost(foes[1]) > 0.0 and _lost(foes[0]) == 0.0, "surukleyerek nisan")

	# Hareket ederken seri atış: yana yürür, rakibe bakar ve vurur.
	foes = await _lineup([Vector3(0, 0, -7.0)])
	var origin := _stick_start()
	_touch(0, origin, true)
	_drag(0, origin + Vector2(screen.x, screen.z) * 110.0)
	await _wait(3)
	_touch(6, game.touch.button_center("light"), true)
	await _wait(45)
	var flat := Vector2(player.velocity.x, player.velocity.z).length()
	print("Ates ederken yurume: %.2f m/sn, bacak agirligi %.2f" % [flat, player.legs_weight()])
	_check(flat > 1.5 and player.legs_weight() > 0.5, "ates ederken yurur")
	_touch(6, game.touch.button_center("light"), false)
	_touch(0, origin, false)
	await _wait(60)
	_check(_lost(foes[0]) > 0.0, "yururken atis isabet eder")

	foes = await _lineup([Vector3(0, 0, -6.0)])
	_touch(5, game.touch.button_center("block"), true)
	await _wait(30)
	var clip := "Spell_Simple_Idle" if mage else "Sword_Block"
	_check(player.fighter.state == &"block" and player.current_clip() == clip, "blok animasyonu")
	_check(not mage or player._barrier.visible, "buyu kalkani gorunur")
	_touch(5, game.touch.button_center("block"), false)
	await _wait(20)
	_check(not mage or not player._barrier.visible, "kalkan kapanir")
	player.fighter.counter_left = 1.0
	_tap("light")
	await _wait(2)
	_check(player.fighter.move == kit["counter"], "karsi saldiri")
	await _wait(60)
	print(director.summary())
	print(game._report())
	if _failures == 0:
		print("CLASS SMOKE OK " + id)
		get_tree().quit(0)
	else:
		get_tree().quit(1)


func _take_class_shots() -> void:
	var player: CharacterBody3D = game.player
	var id: String = player.class_id
	await _wait(60)
	game.encounter.start_wave(0, false)
	_park([])
	_place_player(Vector3(0, 0, 3.0))
	player._visual.rotation.y = game.camera.yaw
	game.camera.distance = 5.0
	game.camera.snap()
	await _wait(40)
	await _save(id + "-gorunum.png")

	var spread := [Vector3(0, 0, -5.0), Vector3(-2.2, 0, -4.5), Vector3(2.2, 0, -4.5), Vector3(0.6, 0, -6.5)]
	game.camera.distance = 9.0
	await _lineup(spread)
	game.camera.snap()
	_tap("light")
	await _wait(20 if id == "mage" else 17)
	await _save(id + "-saldiri.png")
	await _wait(60)

	var frames := [[56], [22], [12]] if id == "mage" else [[22], [23], [42]]
	for i in 3:
		await _lineup(spread)
		game.camera.snap()
		_tap("skill%d" % (i + 1))
		await _wait(frames[i][0])
		await _save("%s-yetenek%d.png" % [id, i + 1])
		await _wait(90)

	# Yürürken saldırı ve nişan oku.
	await _lineup(spread)
	game.camera.distance = 6.0
	game.camera.snap()
	var origin := _stick_start()
	_touch(0, origin, true)
	_drag(0, origin + Vector2(110, 20))
	await _wait(3)
	_touch(6, game.touch.button_center("light"), true)
	await _wait(30)
	await _save(id + "-yururken.png")
	_touch(6, game.touch.button_center("light"), false)
	_touch(0, origin, false)
	await _wait(60)

	await _lineup(spread)
	_touch(5, game.touch.button_center("block"), true)
	await _wait(30)
	await _save(id + "-blok.png")
	get_tree().quit()
