extends Node3D
## Oyun alanı: karakter, düşman dalgaları veya antrenman hedefi, kamera ve kontroller.

const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const DeviceInfo := preload("res://scripts/core/device_info.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Player := preload("res://scripts/game/player.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Progression := preload("res://scripts/combat/progression.gd")
const CharacterPanel := preload("res://scripts/ui/character_panel.gd")
const FollowCamera := preload("res://scripts/game/follow_camera.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Dummy := preload("res://scripts/game/dummy.gd")
const Director := preload("res://scripts/game/combat_director.gd")
const Hud := preload("res://scripts/game/combat_hud.gd")
const Encounter := preload("res://scripts/game/encounter.gd")
const Breakdown := preload("res://scripts/game/gpu_breakdown.gd")
const DUMMY_SPOT := Vector3(3.0, 0.0, -3.0)
const Probe := preload("res://scripts/dev/game_probe.gd")
const WARMUP_SECONDS := 3.0
## Bundan uzun kareler raporda tek tek yazılır.
const LONG_FRAME := 0.07
const LONG_FRAME_LIMIT := 8
const STATE_NAMES := {&"free": "serbest", &"attack": "saldırı", &"dodge": "yuvarlanma",
	&"block": "blok", &"hurt": "darbe", &"dead": "yenik"}

## Menüden seçilir: antrenman mankeni mi, düşman dalgaları mı.
static var training := false

var player: Player
var encounter: Encounter
var camera: FollowCamera
var touch: TouchControls
var dummy: Dummy
var director: Director

var _profile: Dictionary
var _torches: Array[OmniLight3D] = []
var _monitor := PerfMonitor.new()
var _stats: Label
var _time := 0.0
var _last_tick := 0
var _refresh_in := 0.0
var _gpu_total := 0.0
var _gpu_frames := 0
var _gpu_worst := 0.0
var _impact_time := 0.0
var _impact_spikes := 0
var _long_frames: Array[String] = []
var _memory_start := ""
var _interrupted_msec := -100000
var _breakdown: Node
var _breakdown_lines := ""
var _hud: Hud
var _panel: CharacterPanel
var _character_button: Button
## Henüz diske yazılmamış deneyim var.
var _unsaved := false


func _ready() -> void:
	_profile = Profiles.get_profile(Settings.values["profile"])
	Settings.apply()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Kit.build_environment(self, _profile, Settings.values["profile"])
	_torches = Kit.build_room(self, _profile, true)
	Kit.build_embers(self, _profile)

	player = Player.new()
	player.class_id = Settings.values["class"]
	# Otomatik denetim sınıfı komut satırından seçer; kayıtlı ayar değişmez.
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--class="):
			player.class_id = argument.trim_prefix("--class=")
	player.skill_order = (Settings.values["slots"] as Dictionary).get(player.class_id, [0, 1, 2])
	player.character = Progression.load_character(player.class_id)
	add_child(player)
	camera = FollowCamera.new()
	camera.fov = 40.0
	camera.target = player
	add_child(camera)
	camera.snap()
	player.camera_yaw = camera.yaw
	_build_combat()
	_build_ui()

	var arguments := OS.get_cmdline_user_args()
	if arguments.has("--smoke-game") or arguments.has("--shot") \
			or arguments.has("--smoke-battle") or arguments.has("--shot-battle") \
			or arguments.has("--smoke-class") or arguments.has("--shot-class"):
		var probe := Probe.new()
		probe.game = self
		add_child(probe)


func _build_combat() -> void:
	director = Director.new()
	director.player = player
	director.camera = camera
	var targets: Array[CharacterBody3D] = []
	if training:
		dummy = Dummy.new()
		dummy.position = DUMMY_SPOT
		dummy.target = player
		add_child(dummy)
		targets = [dummy]
	else:
		encounter = Encounter.new()
		encounter.player = player
		encounter.fx = director.fx
		targets = []
	director.targets = targets
	director.killed.connect(_on_killed)
	player.targets = targets
	add_child(director)
	if encounter:
		add_child(encounter)
		targets.assign(encounter.enemies)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	touch = TouchControls.new()
	touch.layout = Settings.values["controls"]
	var arguments := OS.get_cmdline_user_args()
	touch.visible = OS.has_feature("mobile") or arguments.has("--shot") \
		or arguments.has("--shot-battle") or arguments.has("--shot-class")
	touch.zoom_requested.connect(camera.zoom)
	touch.action_pressed.connect(_on_action)
	touch.fighter = player.fighter
	touch.skills = player.skills()
	layer.add_child(touch)
	var hud := Hud.new()
	_hud = hud
	hud.player = player
	hud.fighter = player.fighter
	hud.targets = player.targets
	hud.encounter = encounter
	hud.camera = camera
	layer.add_child(hud)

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
	var second := HBoxContainer.new()
	column.add_child(second)
	_character_button = _button(second, "", _open_character)
	_refresh_character_button()
	# Sağ üstte: ortadaki can çubuklarıyla çakışmaz.
	var measure := _button(layer, "GPU ölç", _start_breakdown)
	measure.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)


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


## Yalnız dalgalardaki düşmanlar deneyim verir; antrenman mankeni vermez.
func _on_killed(victim: CharacterBody3D) -> void:
	if encounter == null:
		return
	var fighter := player.fighter
	if fighter.state != &"dead":
		fighter.health = minf(fighter.health + player.stats["life_kill"], fighter.max_health)
	var gained := Progression.add_xp(player.character, Progression.XP.get(victim.kind, 10))
	_unsaved = true
	if gained > 0:
		_hud.celebrate()
		_refresh_character_button()
		_save_character()


func _save_character() -> void:
	var error := Progression.save_character(player.class_id, player.character)
	if error != OK:
		push_warning("Karakter kaydedilemedi: %s" % error_string(error))
	_unsaved = false


func _refresh_character_button() -> void:
	var free := Progression.unspent(player.character)
	_character_button.text = "Karakter (%d)" % free if free > 0 else "Karakter"


## Savaş durur; puanlar dağıtılır.
func _open_character() -> void:
	if _panel or _breakdown:
		return
	_set_frozen(true)
	player.fighter.set_block(false)
	touch.release_all()
	touch.set_process_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_panel = CharacterPanel.new()
	_panel.class_id = player.class_id
	_panel.character = player.character
	_panel.closed.connect(_close_character)
	layer.add_child(_panel)


func _close_character() -> void:
	_panel.get_parent().queue_free()
	_panel = null
	player.apply_character()
	_refresh_character_button()
	touch.set_process_input(true)
	_set_frozen(false)
	_last_tick = 0


func _exit_tree() -> void:
	if _unsaved:
		_save_character()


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


func _on_action(kind: String, aim: Vector2) -> void:
	if kind == "dodge":
		player.dodge()
	elif kind.begins_with("skill"):
		player.skill(int(kind.trim_prefix("skill")) - 1, aim)
	else:
		player.attack(kind, Vector3.INF, aim)


## Farenin gösterdiği zemin noktası.
func _ground_point(at: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(at)
	var normal := camera.project_ray_normal(at)
	if normal.y > -0.01:
		return Vector3.INF
	return origin - normal * (origin.y / normal.y)


func _unhandled_input(event: InputEvent) -> void:
	# Dokunmadan türetilen sahte fare olayları saldırı sayılmaz.
	if event.device == InputEvent.DEVICE_ID_EMULATION or _panel:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				player.dodge()
			KEY_J:
				player.attack("light")
			KEY_K:
				player.attack("heavy")
			KEY_1, KEY_2, KEY_3:
				player.skill(event.physical_keycode - KEY_1)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			player.attack("light", _ground_point(event.position))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			player.attack("heavy", _ground_point(event.position))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(1.1)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_to_menu()


func _process(delta: float) -> void:
	if _panel:
		_last_tick = 0
		return
	# Dalga temizlenince deneyim diske yazılır.
	if _unsaved and encounter and encounter.alive_count() == 0:
		_save_character()
	_time += delta
	var now := Time.get_ticks_usec()
	var frame := (now - _last_tick) / 1000000.0 if _last_tick > 0 else 0.0
	_last_tick = now
	if _time > WARMUP_SECONDS and frame < 1.0 and _breakdown == null:
		_monitor.add_frame(frame)
		_measure(frame)
	Kit.flicker(_torches, _time)
	# Isınma süresi içinde okunur: sorgunun kendisi ölçüme karışmaz.
	if _memory_start.is_empty() and _time > 2.0:
		_memory_start = DeviceInfo.memory_text()

	if _breakdown:
		_stats.text = _breakdown.progress()
		return

	var keys := _keyboard()
	player.move_input = keys if keys != Vector2.ZERO else touch.move
	player.attack_held = touch.light_held
	player.aim_input = touch.preview_aim
	player.sprinting = touch.sprint or Input.is_physical_key_pressed(KEY_SHIFT)
	player.fighter.set_block(touch.block or Input.is_physical_key_pressed(KEY_Q))
	if touch.light_held and player.fighter.ready_for_attack():
		player.attack("light", Vector3.INF, touch.light_aim)

	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = 0.5
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_stats.text = "FPS %d | ortalama %.1f | GPU %.1f ms" % [Engine.get_frames_per_second(), _monitor.average_fps(), gpu]


## Savaş durur, özellikler sırayla kapatılıp ölçülür; sonuç panoya kopyalanır.
func _start_breakdown() -> void:
	if _breakdown:
		return
	_set_frozen(true)
	_breakdown = Breakdown.new()
	_breakdown.game = self
	_breakdown.finished.connect(_end_breakdown)
	add_child(_breakdown)


func _end_breakdown(lines: String) -> void:
	_breakdown = null
	_breakdown_lines = lines
	_last_tick = 0
	_set_frozen(false)
	DisplayServer.clipboard_set(_report())


func _set_frozen(frozen: bool) -> void:
	var mode := Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	var nodes: Array[Node] = [player, director, encounter, dummy]
	for node in nodes:
		if node:
			node.process_mode = mode


## GPU ortalaması ve takılmaların darbe anlarıyla ilişkisi.
func _measure(frame: float) -> void:
	if frame > LONG_FRAME and _long_frames.size() < LONG_FRAME_LIMIT:
		_long_frames.append(_describe(frame))
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if gpu > 0.0:
		_gpu_total += gpu
		_gpu_frames += 1
		_gpu_worst = maxf(_gpu_worst, gpu)
	if Time.get_ticks_msec() - director.last_impact_msec < 200:
		_impact_time += frame
		if frame > 0.04:
			_impact_spikes += 1


## Uzun bir karede oyunda ne oluyordu?
func _describe(frame: float) -> String:
	var now := Time.get_ticks_msec()
	var note := "%.0f. sn %.0f ms (sen %s, %s" % [
		_monitor.elapsed, frame * 1000.0, STATE_NAMES[player.fighter.state], _foes_text(),
	]
	if now - director.last_impact_msec < 500:
		note += ", darbe anı"
	if now - _interrupted_msec < 1500:
		note += ", uygulama kesintisi"
	return note + ")"


func _foes_text() -> String:
	if encounter:
		return "dalga %d, düşman %d" % [encounter.wave + 1, encounter.alive_count()]
	return "hedef " + STATE_NAMES[dummy.fighter.state]


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED,
			NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_interrupted_msec = Time.get_ticks_msec()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _panel:
			_panel.close()
		else:
			_to_menu()
	# Uygulama arka plana alınırken kazanılan deneyim kaybolmasın.
	if _unsaved and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_save_character()
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_last_tick = 0


func _report() -> String:
	var size := DisplayServer.window_get_size()
	return "\n".join([
		"Dark ARPG savaş raporu, sürüm %s" % ProjectSettings.get_setting("application/config/version"),
		"Cihaz: %s | %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"Sınıf: %s | seviye %d" % [Classes.DATA[player.class_id]["name"], player.character["level"]],
		"Çözünürlük: %dx%d | 3D ölçek: %.2f" % [size.x, size.y, _profile["render_scale"]],
		"Profil: %s | kare sınırı: %d" % [_profile["label"], Settings.values["fps_limit"]],
		"Süre: %.0f sn" % _monitor.elapsed,
		"Ortalama FPS: %.1f | en yavaş %%1: %.1f" % [_monitor.average_fps(), _monitor.low_fps()],
		_monitor.spike_text(),
		"Darbe anında >40 ms: %d | darbe anlarının süredeki payı: %%%.0f" % [
			_impact_spikes, 100.0 * _impact_time / maxf(_monitor.elapsed, 0.001),
		],
		"GPU ortalama %.1f ms (en yüksek %.1f) | çizim çağrısı: %d" % [
			_gpu_total / maxi(_gpu_frames, 1), _gpu_worst,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		],
		"Uzun kareler: %s" % ("yok" if _long_frames.is_empty() else "; ".join(_long_frames)),
		"Bellek: başta %s, şimdi %s | görüntü belleği %.0f MB | nesne %d" % [
			_memory_start, DeviceInfo.memory_text(),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.OBJECT_COUNT),
		],
		"Karşılaşma: %s" % _foes_text(),
		director.summary(),
		_breakdown_lines,
	]).strip_edges()


func _copy_report(source: Button) -> void:
	DisplayServer.clipboard_set(_report())
	source.text = "Kopyalandı"


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
