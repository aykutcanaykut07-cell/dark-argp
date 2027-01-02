extends Control
## Can ve dayanıklılık çubukları, düşman can çubukları, dalga bilgisi ve ekran dışı okları.

const Progression := preload("res://scripts/combat/progression.gd")
const WIDTH := 420.0
const LEVEL_NOTE := 3.5

var fighter: RefCounted
## Seviye ve deneyim buradan okunur.
var player: CharacterBody3D
var targets: Array[CharacterBody3D] = []
var encounter: Node
var camera: Camera3D

var _note_left := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Seviye atlandı yazısını gösterir.
func celebrate() -> void:
	_note_left = LEVEL_NOTE


func _process(delta: float) -> void:
	_note_left = maxf(_note_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if fighter == null:
		return
	var screen := get_viewport_rect().size
	# Üst orta: sol üstteki yazı ve düğmelerle çakışmaz.
	var left := maxf((screen.x - WIDTH) / 2.0, 520.0)
	_draw_enemies(screen)
	_bar(Vector2(left, 20.0), WIDTH, 22.0, fighter.health / fighter.max_health, Color(0.72, 0.1, 0.1))
	_bar(Vector2(left, 48.0), WIDTH, 12.0, fighter.stamina / fighter.max_stamina, Color(0.35, 0.65, 0.3))
	var level: int = player.character["level"]
	var share := 1.0 if level >= Progression.MAX_LEVEL else float(player.character["xp"]) / Progression.need(level)
	_bar(Vector2(left, 66.0), WIDTH, 6.0, share, Color(0.9, 0.72, 0.25))
	_text(Vector2(left - 92.0, 42.0), 84.0, "Sv %d" % level, 26, Color(0.95, 0.8, 0.45))
	if _note_left > 0.0:
		_text(Vector2(0, screen.y * 0.3), screen.x, "SEVİYE %d!  Karakter'den puan dağıt" % level, 34, Color(1.0, 0.85, 0.35))
	if encounter:
		_text(Vector2(left, 100.0), WIDTH, "Dalga %d / %d   Kalan: %d" % [
			encounter.wave + 1, encounter.WAVES.size(), encounter.alive_count(),
		], 24, Color(0.9, 0.82, 0.65))
	if fighter.state == &"dead":
		_text(Vector2(0, screen.y * 0.45), screen.x, "YENİLDİN", 72, Color(0.85, 0.15, 0.1))
	else:
		if encounter and encounter.message != "":
			_text(Vector2(0, screen.y * 0.21), screen.x, encounter.message, 56, Color(0.95, 0.8, 0.45))
		if fighter.counter_left > 0.0:
			_text(Vector2(left, 132.0), WIDTH, "Saldır: karşı saldırı!", 30, Color(1.0, 0.85, 0.3))


func _text(at: Vector2, width: float, text: String, size_px: int, color: Color) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, 10, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, color)


func _draw_enemies(screen: Vector2) -> void:
	for target in targets:
		if not target.alive():
			continue
		var chest := target.global_position + Vector3(0, 1.1 * _size_of(target), 0)
		var behind := camera.is_position_behind(chest)
		var body := camera.unproject_position(chest)
		if behind or not Rect2(Vector2.ZERO, screen).has_point(body):
			_draw_arrow(screen, body if not behind else screen - body)
			continue
		# Gövde görünüyorsa çubuk ekranın içinde kalır.
		var at := camera.unproject_position(target.global_position + Vector3(0, 2.2 * _size_of(target), 0))
		at.y = maxf(at.y, 108.0)
		var width := 140.0 * _size_of(target)
		_bar(at - Vector2(width / 2.0, 0.0), width, 10.0, target.fighter.health / target.fighter.max_health,
			Color(0.8, 0.45, 0.15))
		_draw_statuses(at + Vector2(width / 2.0 + 6.0, 0.0), target.fighter)


## Can çubuğunun yanında etki kareleri: yanma, buz, çarpılma.
func _draw_statuses(at: Vector2, foe: RefCounted) -> void:
	var x := at.x
	for entry: Array in [[foe.burn_left, Color(1.0, 0.45, 0.08)], [foe.chill_left, Color(0.4, 0.8, 1.0)], [foe.shock_left, Color(0.75, 0.6, 1.0)]]:
		if entry[0] > 0.0:
			draw_rect(Rect2(x, at.y - 2.0, 14.0, 14.0), entry[1])
			draw_rect(Rect2(x, at.y - 2.0, 14.0, 14.0), Color.BLACK, false, 2.0)
			x += 18.0


func _size_of(target: CharacterBody3D) -> float:
	return target.body_radius / 0.4 if encounter else 1.0


## Ekran dışındaki düşmanın yönü.
func _draw_arrow(screen: Vector2, toward: Vector2) -> void:
	var center := screen / 2.0
	var direction := (toward - center).normalized()
	# Üstte can çubuklarının altında kalır.
	var edge := center.y - (115.0 if direction.y < 0.0 else 34.0)
	var reach := minf((center.x - 34.0) / maxf(absf(direction.x), 0.001), edge / maxf(absf(direction.y), 0.001))
	var tip := center + direction * reach
	var side := direction.orthogonal() * 13.0
	draw_colored_polygon(PackedVector2Array([tip, tip - direction * 26.0 + side, tip - direction * 26.0 - side]),
		Color(0.85, 0.18, 0.12, 0.8))


func _bar(at: Vector2, width: float, height: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, height)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(width * clampf(ratio, 0.0, 1.0), height)), color)
	draw_rect(Rect2(at, Vector2(width, height)), Color(0.75, 0.65, 0.45, 0.7), false, 2.0)
