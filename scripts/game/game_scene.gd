extends Node3D
## Hareket alanı: karakter, kamera, dokunmatik ve klavye kontrolleri.

const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const DeviceInfo := preload("res://scripts/core/device_info.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Player := preload("res://scripts/game/player.gd")
const FollowCamera := preload("res://scripts/game/follow_camera.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Probe := preload("res://scripts/dev/game_probe.gd")
const WARMUP_SECONDS := 3.0

var player: Player
var camera: FollowCamera
var touch: TouchControls
var style_button: Button

var _profile: Dictionary
var _torches: Array[OmniLight3D] = []
var _monitor := PerfMonitor.new()
var _stats: Label
var _time := 0.0
var _last_tick := 0
var _refresh_in := 0.0


func _ready() -> void:
	_profile = Profiles.get_profile(Settings.values["profile"])
	Settings.apply()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Kit.build_environment(self, _profile, Settings.values["profile"])
	_torches = Kit.build_room(self, _profile, true)
	Kit.build_embers(self, _profile)

	player = Player.new()
	add_child(player)
	camera = FollowCamera.new()
	camera.fov = 40.0
	camera.target = player
	add_child(camera)
	camera.snap()
	player.camera_yaw = camera.yaw
	player.walk_style = Settings.values["walk_style"]
	_build_ui()

	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--smoke-game") or arguments.has("--shot"):
		var probe := Probe.new()
		probe.game = self
		add_child(probe)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	touch = TouchControls.new()
	touch.visible = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--shot")
	touch.zoom_requested.connect(camera.zoom)
	layer.add_child(touch)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe_left := 24.0
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var scale_factor := get_viewport().get_visible_rect().size.x / window.x
		safe_left += DisplayServer.get_display_safe_area().position.x * scale_factor
	column.position = Vector2(safe_left, 16.0)
	layer.add_child(column)

	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 24)
	_stats.add_theme_color_override("font_outline_color", Color.BLACK)
	_stats.add_theme_constant_override("outline_size", 6)
	column.add_child(_stats)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	_button(row, "Menü", _to_menu)
	var copy := _button(row, "Raporu kopyala", Callable())
	copy.pressed.connect(_copy_report.bind(copy))
	style_button = _button(row, _style_text(), _toggle_style)


func _style_text() -> String:
	return "Stil: Yürü + Koş" if player.walk_style else "Stil: Koş + Depar"


func _toggle_style() -> void:
	player.walk_style = not player.walk_style
	Settings.set_value("walk_style", player.walk_style)
	style_button.text = _style_text()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(230, 64)
	button.add_theme_font_size_override("font_size", 24)
	if action.is_valid():
		button.pressed.connect(action)
	parent.add_child(button)
	return button


func _keyboard() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direction.y += 1.0
	return direction.normalized()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(1.1)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_to_menu()


func _process(delta: float) -> void:
	_time += delta
	var now := Time.get_ticks_usec()
	var frame := (now - _last_tick) / 1000000.0 if _last_tick > 0 else 0.0
	_last_tick = now
	if _time > WARMUP_SECONDS and frame < 1.0:
		_monitor.add_frame(frame)
	Kit.flicker(_torches, _time)

	var keys := _keyboard()
	player.move_input = keys if keys != Vector2.ZERO else touch.move
	player.sprinting = touch.sprint or Input.is_physical_key_pressed(KEY_SHIFT)

	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = 0.5
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_stats.text = "FPS %d | ortalama %.1f | GPU %.1f ms" % [Engine.get_frames_per_second(), _monitor.average_fps(), gpu]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_to_menu()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_last_tick = 0


func _report() -> String:
	var rid := get_viewport().get_viewport_rid()
	var size := DisplayServer.window_get_size()
	return "\n".join([
		"Dark ARPG hareket raporu, sürüm %s" % ProjectSettings.get_setting("application/config/version"),
		"Cihaz: %s | %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"Çözünürlük: %dx%d | 3D ölçek: %.2f" % [size.x, size.y, _profile["render_scale"]],
		"Profil: %s | kare sınırı: %d" % [_profile["label"], Settings.values["fps_limit"]],
		"Süre: %.0f sn" % _monitor.elapsed,
		_style_text(),
		"Ortalama FPS: %.1f | en yavaş %%1: %.1f" % [_monitor.average_fps(), _monitor.low_fps()],
		"GPU %.1f ms | çizim çağrısı: %d" % [
			RenderingServer.viewport_get_measured_render_time_gpu(rid),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		],
		"Bellek: %s" % DeviceInfo.memory_text(),
	])


func _copy_report(source: Button) -> void:
	DisplayServer.clipboard_set(_report())
	source.text = "Kopyalandı"


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
