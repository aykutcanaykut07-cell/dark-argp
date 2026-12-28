extends Node
## Telefonda ekran kartı süresinin nereye gittiğini ölçer: her adımda bir özellik kapatılır.
## Ölçüm sırasında savaş durur ve kare sınırı kaldırılır (işlemci hızını düşürmesin).

signal finished(lines: String)

const SETTLE := 1.0
const SAMPLE := 2.5

var game: Node3D

var _steps: Array = []
var _results: Array[String] = []
var _index := -1
var _time := 0.0
var _total := 0.0
var _frames := 0
var _restore: Array[Callable] = []


func _ready() -> void:
	_steps = [
		["taban", func() -> void: pass],
		["ay gölgesi kapalı", _no_shadows],
		["parlama kapalı", _no_glow],
		["meşaleler kapalı", _no_torches],
		["karakter ışıkları kapalı", _no_character_lights],
		["karakterler gizli", _no_characters],
		["korlar kapalı", _no_embers],
		["3D ölçek 0,65", _smaller],
	]
	Engine.max_fps = 0
	_next()


func progress() -> String:
	return "Ölçüm %d / %d…" % [mini(_index + 1, _steps.size()), _steps.size()]


func _process(delta: float) -> void:
	_time += delta
	if _time < SETTLE:
		return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_total += gpu
	_frames += 1
	if _time >= SETTLE + SAMPLE:
		_results.append("%s %.1f" % [_steps[_index][0], _total / maxi(_frames, 1)])
		for undo in _restore:
			undo.call()
		_restore.clear()
		_next()


func _next() -> void:
	_index += 1
	_time = 0.0
	_total = 0.0
	_frames = 0
	if _index >= _steps.size():
		Settings.apply()
		finished.emit("Ekran kartı dökümü (ms): " + " | ".join(_results))
		queue_free()
		return
	(_steps[_index][1] as Callable).call()


func _change(object: Object, property: String, value: Variant) -> void:
	var old: Variant = object.get(property)
	object.set(property, value)
	_restore.append(func() -> void: object.set(property, old))


func _children(type: String) -> Array[Node]:
	return game.find_children("*", type, true, false)


func _no_shadows() -> void:
	for light: Node in _children("DirectionalLight3D"):
		_change(light, "shadow_enabled", false)


func _no_glow() -> void:
	for world: Node in _children("WorldEnvironment"):
		_change((world as WorldEnvironment).environment, "glow_enabled", false)


func _no_torches() -> void:
	for light: Node in _children("OmniLight3D"):
		_change(light, "visible", false)


func _no_character_lights() -> void:
	for light in game.player.get_children():
		if light is DirectionalLight3D:
			_change(light, "visible", false)


func _no_characters() -> void:
	for body: Node in _children("CharacterBody3D"):
		_change(body, "visible", false)


func _no_embers() -> void:
	for particles: Node in _children("GPUParticles3D"):
		_change(particles, "visible", false)


func _smaller() -> void:
	_change(get_viewport(), "scaling_3d_scale", 0.65)
