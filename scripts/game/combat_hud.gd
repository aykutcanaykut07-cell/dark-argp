extends Control
## Oyuncunun can ve dayanıklılık çubukları, hedefin can çubuğu.

const WIDTH := 420.0

var fighter: RefCounted
var dummy: Node3D
var camera: Camera3D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if fighter == null:
		return
	var screen := get_viewport_rect().size
	# Üst orta: sol üstteki yazı ve düğmelerle çakışmaz.
	var left := maxf((screen.x - WIDTH) / 2.0, 520.0)
	_bar(Vector2(left, 20.0), WIDTH, 22.0, fighter.health / fighter.max_health, Color(0.72, 0.1, 0.1))
	_bar(Vector2(left, 48.0), WIDTH, 12.0, fighter.stamina / fighter.max_stamina, Color(0.35, 0.65, 0.3))
	_draw_dummy_bar()
	var font := get_theme_default_font()
	if fighter.state == &"dead":
		draw_string_outline(font, Vector2(0, screen.y * 0.45), "YENİLDİN", HORIZONTAL_ALIGNMENT_CENTER, screen.x, 72, 12, Color.BLACK)
		draw_string(font, Vector2(0, screen.y * 0.45), "YENİLDİN", HORIZONTAL_ALIGNMENT_CENTER, screen.x, 72, Color(0.85, 0.15, 0.1))
	elif fighter.counter_left > 0.0:
		draw_string_outline(font, Vector2(left, 96.0), "Saldır: karşı saldırı!", HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 30, 8, Color.BLACK)
		draw_string(font, Vector2(left, 96.0), "Saldır: karşı saldırı!", HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 30, Color(1.0, 0.85, 0.3))


func _draw_dummy_bar() -> void:
	if dummy == null or dummy.fighter.state == &"dead":
		return
	var head := dummy.global_position + Vector3(0, 2.2, 0)
	if camera.is_position_behind(head):
		return
	var at := camera.unproject_position(head) - Vector2(70.0, 0.0)
	_bar(at, 140.0, 12.0, dummy.fighter.health / dummy.fighter.max_health, Color(0.8, 0.45, 0.15))


func _bar(at: Vector2, width: float, height: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, height)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(width * clampf(ratio, 0.0, 1.0), height)), color)
	draw_rect(Rect2(at, Vector2(width, height)), Color(0.75, 0.65, 0.45, 0.7), false, 2.0)
