extends Control
## Çoklu dokunma: sol altta joystick, sağ altta koşma düğmesi, iki parmakla yakınlaştırma.

signal zoom_requested(factor: float)

const RADIUS := 110.0
const DEAD_ZONE := 0.12
const SPRINT_RADIUS := 78.0

var move := Vector2.ZERO
var sprint := false

var _stick_finger := -1
var _origin := Vector2.ZERO
var _fingers := {}


static func stick_value(offset: Vector2, radius: float) -> Vector2:
	var value := offset.limit_length(radius) / radius
	return Vector2.ZERO if value.length() < DEAD_ZONE else value


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func sprint_center() -> Vector2:
	var screen := get_viewport_rect().size
	return screen - Vector2(190.0, 150.0)


func _rest_position() -> Vector2:
	return Vector2(220.0, get_viewport_rect().size.y - 170.0)


func release_all() -> void:
	_stick_finger = -1
	_fingers.clear()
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
	if at.distance_to(sprint_center()) <= SPRINT_RADIUS * 1.25:
		sprint = not sprint
	elif _stick_finger < 0 and at.x < screen.x * 0.5 and at.y > screen.y * 0.3:
		_stick_finger = finger
		_origin = at
	elif at.y > screen.y * 0.2:
		_fingers[finger] = at
	queue_redraw()


func _drag(finger: int, at: Vector2) -> void:
	if finger == _stick_finger:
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
	queue_redraw()


func _draw() -> void:
	var center := _origin if _stick_finger >= 0 else _rest_position()
	draw_circle(center, RADIUS, Color(1, 1, 1, 0.08))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(center + move * RADIUS, 44.0, Color(0.9, 0.75, 0.5, 0.6))
	var button := sprint_center()
	draw_circle(button, SPRINT_RADIUS, Color(0.9, 0.55, 0.2, 0.55) if sprint else Color(1, 1, 1, 0.1))
	draw_arc(button, SPRINT_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0, true)
	var font := get_theme_default_font()
	draw_string(font, button + Vector2(-SPRINT_RADIUS, 11.0), "Koş", HORIZONTAL_ALIGNMENT_CENTER, SPRINT_RADIUS * 2.0, 30)
