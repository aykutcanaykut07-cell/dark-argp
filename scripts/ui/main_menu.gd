extends Control
## Dokunmatik ana menü.

const GameScene := preload("res://scripts/game/game_scene.gd")
const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const ControlEditor := preload("res://scripts/ui/control_editor.gd")
const CharacterPanel := preload("res://scripts/ui/character_panel.gd")
const Progression := preload("res://scripts/combat/progression.gd")

var _class_button: Button
var _profile_button: Button
var _limit_button: Button
var _menu: CenterContainer
var _editor: ControlEditor
var _panel: CharacterPanel


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.04, 0.07)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	_menu = center
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)

	_label(box, "DARK ARPG", 56)
	_label(box, "Aşama 6 sürümü %s" % ProjectSettings.get_setting("application/config/version"), 22)
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", 8)
	box.add_child(hero)
	_class_button = _button(hero, "", _cycle_class)
	_class_button.custom_minimum_size.x = 226.0
	_button(hero, "Karakter", _open_character).custom_minimum_size.x = 226.0
	_button(box, "Savaşa gir", _play.bind(false))
	_button(box, "Antrenman mankeni", _play.bind(true))
	_button(box, "Grafik testini başlat", _start)
	_button(box, "Kontrolleri düzenle", _edit_controls)
	_profile_button = _button(box, "", _cycle_profile)
	_limit_button = _button(box, "", _cycle_limit)
	_button(box, "Çıkış", func() -> void: get_tree().quit())
	_refresh()

	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--smoke"):
		_start.call_deferred()
	elif arguments.has("--smoke-game") or arguments.has("--shot"):
		_play.call_deferred(true)
	elif arguments.has("--smoke-battle") or arguments.has("--shot-battle") \
			or arguments.has("--smoke-class") or arguments.has("--shot-class"):
		_play.call_deferred(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(_panel):
			_panel.close()
		elif is_instance_valid(_editor):
			_editor.close()
		else:
			get_tree().quit()


func _edit_controls() -> void:
	_menu.visible = false
	_editor = ControlEditor.new()
	_editor.closed.connect(func() -> void: _menu.visible = true)
	add_child(_editor)


func _open_character() -> void:
	_menu.visible = false
	_panel = CharacterPanel.new()
	_panel.class_id = Settings.values["class"]
	_panel.character = Progression.load_character(_panel.class_id)
	_panel.closed.connect(func() -> void:
		_panel.queue_free()
		_menu.visible = true)
	add_child(_panel)


func _label(parent: Node, text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(460, 62)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _play(training: bool) -> void:
	AppLog.info("Antrenman açılıyor" if training else "Savaş açılıyor")
	GameScene.training = training
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _start() -> void:
	AppLog.info("Grafik testi açılıyor")
	get_tree().change_scene_to_file("res://scenes/benchmark.tscn")


func _cycle_class() -> void:
	var index := (Classes.ORDER.find(Settings.values["class"]) + 1) % Classes.ORDER.size()
	Settings.set_value("class", Classes.ORDER[index])
	_refresh()


func _cycle_profile() -> void:
	Settings.set_value("profile", Profiles.next_id(Settings.values["profile"]))
	_refresh()


func _cycle_limit() -> void:
	var limits: Array = Settings.FPS_LIMITS
	var index := (limits.find(Settings.values["fps_limit"]) + 1) % limits.size()
	Settings.set_value("fps_limit", limits[index])
	_refresh()


func _refresh() -> void:
	_class_button.text = "Sınıf: %s" % Classes.DATA[Settings.values["class"]]["name"]
	_profile_button.text = "Grafik: %s" % Profiles.get_profile(Settings.values["profile"])["label"]
	_limit_button.text = "Kare sınırı: %d FPS" % Settings.values["fps_limit"]
