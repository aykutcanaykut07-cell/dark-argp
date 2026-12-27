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
	_check(player.walk_style and player.gait_name == "Walk", "tam itiste yuruyus animasyonu")

	# İkinci parmak joystick basılıyken koşma düğmesine dokunur.
	var button: Vector2 = game.touch.sprint_center()
	_touch(1, button, true)
	_touch(1, button, false)
	await _wait(30)
	_check(game.touch.sprint and player.gait_name == "Jog_Fwd", "iki parmakla kosu")

	await _wait(600)
	print("Duvara dayandi: %s" % player.position)
	_check(absf(player.position.x) < 15.0 and absf(player.position.z) < 15.0, "duvar carpismasi")

	_touch(0, origin, false)
	await _wait(40)
	_check(player.velocity.length() < 0.05 and player.gait_name == "Idle", "birakinca durma")

	# Diğer stil: aynı itiş koşturur, düğme depara kaldırır.
	game.style_button.pressed.emit()
	_check(not player.walk_style, "stil dugmesi")
	player.position = Vector3.ZERO
	_touch(1, button, true)
	_touch(1, button, false)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(77, -185))
	await _wait(45)
	_check(player.gait_name == "Jog_Fwd", "kos + depar: tam itis")
	_touch(1, button, true)
	_touch(1, button, false)
	await _wait(30)
	_check(player.gait_name == "Sprint", "kos + depar: depar")
	_touch(1, button, true)
	_touch(1, button, false)
	_touch(0, origin, false)
	game.style_button.pressed.emit()
	await _wait(10)

	var before: float = game.camera.distance
	_touch(2, Vector2(origin.x * 3.5, origin.y * 0.8), true)
	_touch(3, Vector2(origin.x * 4.0, origin.y * 0.8), true)
	_drag(3, Vector2(origin.x * 4.4, origin.y * 0.8))
	_touch(2, Vector2.ZERO, false)
	_touch(3, Vector2.ZERO, false)
	_check(game.camera.distance < before, "iki parmakla yakinlastirma")

	if _failures == 0:
		print("GAME SMOKE OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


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
	get_tree().quit()
