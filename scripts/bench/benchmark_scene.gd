extends Node3D
## Grafik yük testi: ışık, gölge, sis, parçacık ve çok sayıda model.
## Modeller yer tutucudur; iskelet animasyonu yükü bu testte ölçülmez.

const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const PerfMonitor := preload("res://scripts/core/perf_monitor.gd")
const WARMUP_SECONDS := 3.0
## İlk LOOK_COUNT satır görünüm seçeneğidir; sonuncusu ısınma etkisini görmek içindir.
const DIAG_VARIANTS := [
	"Şimdiki", "A: hafif meşale gölgesi", "B: tek meşale gölgesi",
	"C: meşale gölgesi yok", "D: gölge yok, 4 meşale ışığı", "Şimdiki (tekrar)",
]
const LOOK_NAMES := ["Şimdiki", "A", "B", "C", "D"]
const LOOK_COUNT := 5

var _profile: Dictionary
var _monitor := PerfMonitor.new()
var _camera: Camera3D
var _torches: Array[OmniLight3D] = []
var _figures: Array[Node3D] = []
var _stats: Label
var _time := 0.0
var _last_tick := 0
var _refresh_in := 0.0
var _low := 0.0
var _low_in := 0.0
var _smoke := false
var _look := 0
var _gpu_ms := 0.0
var _cpu_ms := 0.0
var _memory := "ölçülemiyor"
var _memory_in := 0.0
var _diag_index := -1
var _diag_settle := 3.0
var _diag_measure := 7.0
var _diag_time := 0.0
var _diag_frames := 0
var _diag_seconds := 0.0
var _diag_gpu := 0.0
var _diag_lines := PackedStringArray()


func _ready() -> void:
	_profile = Profiles.get_profile(Settings.values["profile"])
	Settings.apply()
	_build_environment()
	_build_room()
	_build_figures()
	_build_embers()
	_camera = Camera3D.new()
	_camera.fov = 45.0
	add_child(_camera)
	_build_ui()
	_update_camera()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if OS.get_cmdline_user_args().has("--smoke"):
		# Duman testi teşhis akışının tamamını kısa sürelerle dolaşır.
		_smoke = true
		_diag_settle = 0.0
		_diag_measure = 0.05
		_start_diag()


func _exit_tree() -> void:
	Settings.apply()


func _process(delta: float) -> void:
	_time += delta
	var now := Time.get_ticks_usec()
	var frame := (now - _last_tick) / 1000000.0 if _last_tick > 0 else 0.0
	_last_tick = now
	# Isınma karelerini ve uygulamadan çıkış boşluklarını sayma.
	var rid := get_viewport().get_viewport_rid()
	_gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_cpu_ms = RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
	if _diag_index >= 0:
		if frame > 0.0 and frame < 1.0:
			_step_diag(frame)
	elif _time > WARMUP_SECONDS and frame < 1.0:
		_monitor.add_frame(frame)

	for i in _torches.size():
		_torches[i].light_energy = 2.2 + sin(_time * 9.0 + i * 2.1) * 0.35 + sin(_time * 23.0 + i) * 0.15
	for i in _figures.size():
		_figures[i].rotation.y += delta * 0.6
		_figures[i].position.y = absf(sin(_time * 2.0 + i)) * 0.12
	_update_camera()
	_update_stats(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_to_menu()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_last_tick = 0


func _update_camera() -> void:
	# Teşhis sırasında her ölçüm aynı açıdan yapılır.
	var angle := 0.6 if _diag_index >= 0 else _time * 0.12
	_camera.position = Vector3(sin(angle) * 11.0, 10.0, cos(angle) * 11.0)
	_camera.look_at(Vector3(0, 0.5, 0))


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.035, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.26, 0.4)
	environment.ambient_light_energy = 0.6
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.09, 0.1, 0.16)
	environment.fog_density = 0.018
	environment.glow_enabled = _profile["glow"]
	environment.glow_intensity = 0.6
	# Hacimsel sis ve SSAO yalnızca PC'deki Forward+ renderer'da vardır.
	if RenderingServer.get_current_rendering_method() == "forward_plus" and Settings.values["profile"] == "high":
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.025
		environment.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 38, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = _profile["shadows"]
	# Oda küçük: iki bölme ve kısa mesafe daha az çizim, daha keskin gölge verir.
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 40.0
	add_child(moon)


func _stone(tint: Color, seed_value: int) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.45, 0.45, 0.45))
	ramp.set_color(1, Color.WHITE)
	var albedo := NoiseTexture2D.new()
	albedo.noise = noise
	albedo.seamless = true
	albedo.color_ramp = ramp
	var normal := NoiseTexture2D.new()
	normal.noise = noise
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 6.0
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = albedo
	material.normal_enabled = true
	material.normal_texture = normal
	material.roughness = 0.85
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(0.3, 0.3, 0.3)
	return material


func _mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


func _build_room() -> void:
	# Zemin 4 m'lik parçalıdır: her parça yalnızca kendine ulaşan ışıkları hesaplar.
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(4, 4)
	var floor_material := _stone(Color(0.32, 0.3, 0.3), 7)
	floor_material.uv1_triplanar = false
	floor_material.uv1_scale = Vector3.ONE
	for x in 8:
		for z in 8:
			var tile := _mesh(self, floor_mesh, floor_material, Vector3(x * 4.0 - 14.0, 0, z * 4.0 - 14.0))
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var wall_material := _stone(Color(0.27, 0.26, 0.3), 19)
	var wall := BoxMesh.new()
	wall.size = Vector3(32, 2.0, 1)
	for i in 4:
		var angle := i * PI / 2.0
		var instance := _mesh(self, wall, wall_material, Vector3(sin(angle) * 15.5, 1.0, cos(angle) * 15.5))
		instance.rotation.y = angle

	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.45
	pillar.bottom_radius = 0.6
	pillar.height = 3.2
	var flame := SphereMesh.new()
	flame.radius = 0.14
	flame.height = 0.36
	var flame_material := StandardMaterial3D.new()
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.albedo_color = Color(1.0, 0.55, 0.15)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.45, 0.1)
	flame_material.emission_energy_multiplier = 3.0

	var count: int = _profile["torches"]
	for i in 8:
		var angle := i * TAU / 8.0
		var base := Vector3(sin(angle) * 7.5, 0, cos(angle) * 7.5)
		_mesh(self, pillar, wall_material, base + Vector3(0, 1.6, 0))
		if i >= count:
			continue
		var light_at := base * 0.88 + Vector3(0, 2.4, 0)
		_mesh(self, flame, flame_material, light_at)
		var torch := OmniLight3D.new()
		torch.position = light_at
		torch.light_color = Color(1.0, 0.58, 0.25)
		torch.omni_range = 8.0
		# Nokta ışık gölgesi pahalıdır: yalnızca iki meşalede.
		torch.shadow_enabled = _profile["shadows"] and i < 2
		add_child(torch)
		_torches.append(torch)


func _build_figures() -> void:
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.35, 0.36, 0.4)
	armor.metallic = 0.8
	armor.roughness = 0.35
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.28, 0.05, 0.06)
	cloth.roughness = 0.9
	var body := CapsuleMesh.new()
	body.radius = 0.28
	body.height = 1.1
	var head := SphereMesh.new()
	head.radius = 0.19
	head.height = 0.38
	var shoulders := BoxMesh.new()
	shoulders.size = Vector3(0.82, 0.18, 0.32)
	var sword := BoxMesh.new()
	sword.size = Vector3(0.07, 1.0, 0.03)

	var count: int = _profile["figures"]
	for i in count:
		var ring := 1.8 + (i / 8) * 1.1
		var angle := (i % 8) * TAU / 8.0 + (i / 8) * 0.4
		var figure := Node3D.new()
		figure.position = Vector3(sin(angle) * ring, 0, cos(angle) * ring)
		add_child(figure)
		_mesh(figure, body, cloth, Vector3(0, 0.75, 0))
		_mesh(figure, head, armor, Vector3(0, 1.48, 0))
		_mesh(figure, shoulders, armor, Vector3(0, 1.17, 0))
		_mesh(figure, sword, armor, Vector3(0.48, 0.85, 0.1))
		_figures.append(figure)


func _build_embers() -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9, 0.2, 9)
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.1
	process.gravity = Vector3(0.1, 0.15, 0)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark.albedo_color = Color(1.0, 0.5, 0.15)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = spark
	var embers := GPUParticles3D.new()
	embers.amount = _profile["particles"]
	embers.lifetime = 5.0
	embers.preprocess = 5.0
	embers.process_material = process
	embers.draw_pass_1 = quad
	embers.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	add_child(embers)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_safe_area(margin)
	layer.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 24)
	_stats.add_theme_color_override("font_outline_color", Color.BLACK)
	_stats.add_theme_constant_override("outline_size", 6)
	column.add_child(_stats)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	_button(row, "Menü", _on_menu)
	_button(row, "Grafik: %s" % _profile["label"], _on_profile)
	_button(row, "Raporu kopyala", _on_copy)
	_button(row, "Görünüm: Şimdiki", _on_look)
	_button(row, "Karşılaştır (60 sn)", _on_diag)


func _on_menu(_source: Button) -> void:
	_to_menu()


func _on_profile(_source: Button) -> void:
	Settings.set_value("profile", Profiles.next_id(Settings.values["profile"]))
	get_tree().reload_current_scene()


func _on_copy(source: Button) -> void:
	var report := _report()
	DisplayServer.clipboard_set(report)
	var file := FileAccess.open("user://last_report.txt", FileAccess.WRITE)
	if file:
		file.store_string(report)
	source.text = "Kopyalandı"


func _on_diag(_source: Button) -> void:
	if _diag_index < 0:
		_start_diag()


func _start_diag() -> void:
	_diag_lines.clear()
	_diag_index = 0
	_reset_diag_counters()
	if not _smoke:
		Engine.max_fps = 0
	_apply_variant(0)


func _reset_diag_counters() -> void:
	_diag_time = 0.0
	_diag_frames = 0
	_diag_seconds = 0.0
	_diag_gpu = 0.0


## Meşale ayarını seçilen görünüme göre kurar; 0 ve son satır şimdiki görünümdür.
func _apply_variant(index: int) -> void:
	var casting := 2
	if index == 2:
		casting = 1
	elif index == 3 or index == 4:
		casting = 0
	for i in _torches.size():
		_torches[i].shadow_enabled = _profile["shadows"] and i < casting
		_torches[i].omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID if index == 1 else OmniLight3D.SHADOW_CUBE
		_torches[i].visible = index != 4 or (i != 1 and i != 4)


func _on_look(source: Button) -> void:
	if _diag_index >= 0:
		return
	_look = (_look + 1) % LOOK_COUNT
	_apply_variant(_look)
	source.text = "Görünüm: %s" % LOOK_NAMES[_look]
	# Ortalama yalnızca ekrandaki görünümü ölçsün.
	_monitor = PerfMonitor.new()
	_low = 0.0


func _step_diag(frame: float) -> void:
	_diag_time += frame
	if _diag_time <= _diag_settle:
		return
	_diag_frames += 1
	_diag_seconds += frame
	_diag_gpu += _gpu_ms
	if _diag_time < _diag_settle + _diag_measure:
		return
	_diag_lines.append("%s: %.1f FPS | GPU %.1f ms" % [
		DIAG_VARIANTS[_diag_index], _diag_frames / _diag_seconds, _diag_gpu / _diag_frames,
	])
	_diag_index += 1
	_reset_diag_counters()
	if _diag_index < DIAG_VARIANTS.size():
		_apply_variant(_diag_index)
		return
	_diag_index = -1
	_apply_variant(_look)
	Settings.apply()
	# Teşhis kareleri normal ortalamaya karışmasın.
	_monitor = PerfMonitor.new()
	_low = 0.0
	if _smoke:
		print(_report())
		print("SMOKE OK")
		get_tree().quit()


func _button(parent: Node, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 72)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action.bind(button))
	parent.add_child(button)


## Çentik ve yuvarlak köşelerin altında kalmamak için kenar boşluğu.
func _apply_safe_area(margin: MarginContainer) -> void:
	var sides := {"left": 24.0, "top": 16.0, "right": 24.0, "bottom": 16.0}
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var window := Vector2(DisplayServer.window_get_size())
		var scale_factor := get_viewport().get_visible_rect().size / window
		sides["left"] += safe.position.x * scale_factor.x
		sides["top"] += safe.position.y * scale_factor.y
		sides["right"] += maxf(0.0, window.x - safe.end.x) * scale_factor.x
		sides["bottom"] += maxf(0.0, window.y - safe.end.y) * scale_factor.y
	for side: String in sides:
		margin.add_theme_constant_override("margin_" + side, int(sides[side]))


func _update_stats(delta: float) -> void:
	_refresh_in -= delta
	_low_in -= delta
	_memory_in -= delta
	# Android'de bellek sorgusu yavaştır; seyrek yapılır.
	if _memory_in <= 0.0:
		_memory_in = 30.0
		_memory = _memory_text()
	if _low_in <= 0.0:
		_low_in = 5.0
		_low = _monitor.low_fps()
	if _refresh_in > 0.0:
		return
	_refresh_in = 0.5
	var minutes := int(_monitor.elapsed) / 60
	var seconds := int(_monitor.elapsed) % 60
	var last_line := "Süre %02d:%02d%s" % [minutes, seconds, "  (10 dakika tamam)" if minutes >= 10 else ""]
	if _diag_index >= 0:
		last_line = "Ölçüm %d/%d: %s" % [_diag_index + 1, DIAG_VARIANTS.size(), DIAG_VARIANTS[_diag_index]]
	elif not _diag_lines.is_empty():
		last_line += "  | ölçüm bitti, raporu kopyala"
	_stats.text = "FPS %d | ortalama %.1f | en yavaş %%1: %.1f\nGPU %.1f ms | CPU %.1f ms\nBellek %s | görüntü belleği %.0f MB\n%s" % [
		Engine.get_frames_per_second(), _monitor.average_fps(), _low,
		_gpu_ms, _cpu_ms,
		_memory,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		last_line,
	]


## Sürecin kullandığı RAM. Android'de sistem sorgusu, Linux'ta /proc okunur.
func _memory_text() -> String:
	if OS.get_name() == "Android" and Engine.has_singleton("JavaClassWrapper"):
		var debug: Variant = Engine.get_singleton("JavaClassWrapper").call("wrap", "android.os.Debug")
		if debug != null:
			var kilobytes: Variant = debug.getPss()
			if kilobytes is int and kilobytes > 0:
				return "%.0f MB" % (kilobytes / 1024.0)
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	if file:
		while not file.eof_reached():
			var line := file.get_line()
			if line.begins_with("VmRSS:"):
				return "%.0f MB" % (line.get_slice(":", 1).strip_edges().to_int() / 1024.0)
	return "ölçülemiyor"


func _report() -> String:
	var per_minute := PackedStringArray()
	for value in _monitor.minute_fps:
		per_minute.append("%.1f" % value)
	var size := DisplayServer.window_get_size()
	return "\n".join([
		"Dark ARPG raporu, sürüm %s" % ProjectSettings.get_setting("application/config/version"),
		"Cihaz: %s | %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()],
		"GPU: %s | renderer: %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()],
		"Çözünürlük: %dx%d | 3D ölçek: %.2f" % [size.x, size.y, _profile["render_scale"]],
		"Profil: %s | kare sınırı: %d" % [_profile["label"], Settings.values["fps_limit"]],
		"Süre: %.0f sn" % _monitor.elapsed,
		"Ortalama FPS: %.1f | en yavaş %%1: %.1f" % [_monitor.average_fps(), _monitor.low_fps()],
		"Dakika dakika FPS: %s" % (", ".join(per_minute) if not per_minute.is_empty() else "1 dakikadan kısa"),
		"Ekran: %.0f Hz | çizim çağrısı: %d | GPU %.1f ms | CPU %.1f ms" % [
			DisplayServer.screen_get_refresh_rate(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			_gpu_ms, _cpu_ms,
		],
		"Bellek: %s | görüntü belleği: %.0f MB" % [
			_memory_text(),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		],
		"Not: modeller yer tutucu, iskelet animasyonu yok.",
		"Ekrandaki görünüm: %s" % LOOK_NAMES[_look],
		"Karşılaştırma:\n" + "\n".join(_diag_lines) if not _diag_lines.is_empty() else "Karşılaştırma: yapılmadı",
	])


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
