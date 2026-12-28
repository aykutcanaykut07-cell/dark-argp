extends Control
## Çoklu dokunma: sol altta joystick, sağ altta savaş ve koşma düğmeleri, iki parmakla yakınlaştırma.

signal zoom_requested(factor: float)
## "light", "heavy", "dodge" veya "skill1".."skill3".
signal action_pressed(kind: String)

const Skills := preload("res://scripts/combat/skills.gd")
const RADIUS := 110.0
const DEAD_ZONE := 0.12
const SPRINT_RADIUS := 58.0
const BUTTONS := {
	"light": {"offset": Vector2(170, 170), "radius": 100.0, "text": "Saldır"},
	"heavy": {"offset": Vector2(350, 110), "radius": 70.0, "text": "Ağır"},
	"dodge": {"offset": Vector2(330, 270), "radius": 70.0, "text": "Yuvarlan"},
	"block": {"offset": Vector2(150, 370), "radius": 70.0, "text": "Blok"},
	"skill1": {"offset": Vector2(510, 230), "radius": 60.0, "text": ""},
	"skill2": {"offset": Vector2(430, 400), "radius": 60.0, "text": ""},
	"skill3": {"offset": Vector2(280, 490), "radius": 60.0, "text": ""},
}

var move := Vector2.ZERO
var sprint := false
var block := false
var light_held := false
## Yetenek düğmeleri bekleme süresini buradan okur.
var fighter: RefCounted
var skills: Array = []

var _cooling := false

var _stick_finger := -1
var _origin := Vector2.ZERO
var _fingers := {}
## Parmak -> basılı tuttuğu düğme.
var _held := {}


static func stick_value(offset: Vector2, radius: float) -> Vector2:
	var value := offset.limit_length(radius) / radius
	return Vector2.ZERO if value.length() < DEAD_ZONE else value


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func sprint_center() -> Vector2:
	return get_viewport_rect().size - Vector2(500.0, 90.0)


func button_center(kind: String) -> Vector2:
	return get_viewport_rect().size - (BUTTONS[kind]["offset"] as Vector2)


func _button_at(at: Vector2) -> String:
	for kind: String in BUTTONS:
		if at.distance_to(button_center(kind)) <= BUTTONS[kind]["radius"] * 1.12:
			return kind
	return ""


func _update_held() -> void:
	block = _held.values().has("block")
	light_held = _held.values().has("light")


func _rest_position() -> Vector2:
	return Vector2(220.0, get_viewport_rect().size.y - 170.0)


func release_all() -> void:
	_stick_finger = -1
	_fingers.clear()
	_held.clear()
	_update_held()
	move = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_all()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)


func _press(finger: int, at: Vector2) -> void:
	var screen := get_viewport_rect().size
	var kind := _button_at(at)
	if kind != "":
		_held[finger] = kind
		_update_held()
		if kind != "block":
			action_pressed.emit(kind)
	elif at.distance_to(sprint_center()) <= SPRINT_RADIUS * 1.25:
		sprint = not sprint
	elif _stick_finger < 0 and at.x < screen.x * 0.5 and at.y > screen.y * 0.3:
		_stick_finger = finger
		_origin = at
	elif at.y > screen.y * 0.2:
		_fingers[finger] = at
	queue_redraw()


## Parmağı kaldırmadan Saldır'dan Blok'a kaydırmak hemen blok yapar; geri kaydırınca saldırır.
func _slide(finger: int, at: Vector2) -> void:
	var kind := _button_at(at)
	var current: String = _held[finger]
	if kind == "block" and current != "block":
		_held[finger] = kind
	elif current == "block" and (kind == "light" or kind == "heavy"):
		_held[finger] = kind
		action_pressed.emit(kind)
	else:
		return
	_update_held()
	queue_redraw()


func _drag(finger: int, at: Vector2) -> void:
	if _held.has(finger):
		_slide(finger, at)
	elif finger == _stick_finger:
		move = stick_value(at - _origin, RADIUS)
		queue_redraw()
	elif _fingers.has(finger):
		var before := _spread()
		_fingers[finger] = at
		var after := _spread()
		if before > 10.0 and after > 10.0:
			zoom_requested.emit(before / after)


func _spread() -> float:
	if _fingers.size() != 2:
		return 0.0
	var points := _fingers.values()
	var first: Vector2 = points[0]
	return first.distance_to(points[1])


func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		move = Vector2.ZERO
	_fingers.erase(finger)
	_held.erase(finger)
	_update_held()
	queue_redraw()


func _process(_delta: float) -> void:
	if fighter == null:
		return
	var cooling := skills.any(func(id: String) -> bool: return fighter.cooldown_left(id) > 0.0)
	if cooling or _cooling:
		queue_redraw()
	_cooling = cooling


func _draw_skill(index: int, at: Vector2, radius: float, down: bool) -> void:
	var data: Dictionary = Skills.DATA[skills[index]]
	var color: Color = data["color"]
	var left: float = fighter.cooldown_left(skills[index]) if fighter else 0.0
	var fill := Color(color, 0.55) if down else Color(color.darkened(0.7), 0.6)
	draw_circle(at, radius, fill)
	var font := get_theme_default_font()
	if left > 0.0:
		# Kalan bekleme: karartılmış dilim ve saniye.
		var points := PackedVector2Array([at])
		var share := clampf(left / float(data["cooldown"]), 0.0, 1.0)
		for i in 33:
			points.append(at + Vector2.UP.rotated(-TAU * share * i / 32.0) * radius)
		draw_colored_polygon(points, Color(0, 0, 0, 0.65))
		draw_arc(at, radius, 0.0, TAU, 48, Color(color, 0.35), 3.0, true)
		draw_string(font, at + Vector2(-radius, 11.0), "%d" % ceili(left), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 32)
	else:
		draw_arc(at, radius, 0.0, TAU, 48, Color(color, 0.95), 4.0, true)
		draw_string(font, at + Vector2(-radius, 9.0), data["label"], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 24)


func _draw() -> void:
	var center := _origin if _stick_finger >= 0 else _rest_position()
	draw_circle(center, RADIUS, Color(1, 1, 1, 0.08))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(center + move * RADIUS, 44.0, Color(0.9, 0.75, 0.5, 0.6))
	var button := sprint_center()
	draw_circle(button, SPRINT_RADIUS, Color(0.9, 0.55, 0.2, 0.55) if sprint else Color(1, 1, 1, 0.1))
	draw_arc(button, SPRINT_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0, true)
	var font := get_theme_default_font()
	draw_string(font, button + Vector2(-SPRINT_RADIUS, 10.0), "Koş", HORIZONTAL_ALIGNMENT_CENTER, SPRINT_RADIUS * 2.0, 28)
	for kind: String in BUTTONS:
		var at := button_center(kind)
		var radius: float = BUTTONS[kind]["radius"]
		var down := _held.values().has(kind)
		if kind.begins_with("skill"):
			var index := int(kind.trim_prefix("skill")) - 1
			if index < skills.size():
				_draw_skill(index, at, radius, down)
			continue
		draw_circle(at, radius, Color(0.8, 0.3, 0.2, 0.6) if down else Color(0.1, 0.08, 0.07, 0.4))
		draw_arc(at, radius, 0.0, TAU, 48, Color(0.85, 0.7, 0.45, 0.65), 3.0, true)
		var size_px := 34 if kind == "light" else 25
		draw_string(font, at + Vector2(-radius, size_px * 0.36), BUTTONS[kind]["text"], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_px)
