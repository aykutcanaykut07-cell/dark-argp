extends Node
## Otomatik denetim: gerçek dokunma olaylarıyla karakteri yürütür.
## --smoke-game davranışı doğrular, --shot ekran görüntüsü alır.

var game: Node3D
var _failures := 0


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--shot"):
		_take_shots.call_deferred()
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

	if _failures == 0:
		print("GAME SMOKE OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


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
