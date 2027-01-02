extends Control
## Çoklu dokunma: solda joystick, sağda dairesel savaş düğmeleri, iki parmakla yakınlaştırma.
## Saldır, Ağır ve yetenek düğmelerinde parmağı sürüklemek nişan alır.
## editing açıkken düğmeler eylem yapmaz, sürüklenip taşınır.

signal zoom_requested(factor: float)
## kind: "light", "heavy", "dodge" veya "skill1".."skill3". aim: sürükleme yönü (ekran), yoksa sıfır.
signal action_pressed(kind: String, aim: Vector2)
## Düzenleme sırasında seçilen veya taşınan kontrol.
signal edit_changed

const Skills := preload("res://scripts/combat/skills.gd")
const Layout := preload("res://scripts/core/control_layout.gd")
const DEAD_ZONE := 0.12
## Bundan kısa sürükleme nişan sayılmaz.
const AIM_DRAG := 44.0

var layout := {}
var editing := false
var selected := ""

var move := Vector2.ZERO
var sprint := false
var block := false
var light_held := false
## Basılı Saldır'ın ve herhangi bir düğmenin sürükleme yönü.
var light_aim := Vector2.ZERO
var preview_aim := Vector2.ZERO
## Yetenek düğmeleri bekleme süresini buradan okur.
var fighter: RefCounted
var skills: Array = []

var _cooling := false

var _stick_finger := -1
var _origin := Vector2.ZERO
var _fingers := {}
## Parmak -> basılı tuttuğu düğme, bastığı nokta ve nişan yönü.
var _held := {}
var _pressed_at := {}
var _aims := {}
var _edit_finger := -1
var _grab := Vector2.ZERO


static func stick_value(offset: Vector2, radius: float) -> Vector2:
	var value := offset.limit_length(radius) / radius
	return Vector2.ZERO if value.length() < DEAD_ZONE else value


static func aim_value(offset: Vector2) -> Vector2:
	return offset.normalized() if offset.length() > AIM_DRAG else Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func button_center(kind: String) -> Vector2:
	return Layout.center(layout, kind, get_viewport_rect().size)


func sprint_center() -> Vector2:
	return button_center("run")


func _radius(kind: String) -> float:
	return Layout.radius(layout, kind)


## Dokunulan düğme; üst üste binenlerde merkezi görece en yakın olan.
func _button_at(at: Vector2) -> String:
	var best := ""
	var best_share := 1.12
	for kind: String in Layout.DEFAULT:
		if kind == "stick":
			continue
		var share := at.distance_to(button_center(kind)) / _radius(kind)
		if share <= best_share:
			best = kind
			best_share = share
	return best


static func _aims_by_drag(kind: String) -> bool:
	return kind == "light" or kind == "heavy" or kind.begins_with("skill")


## Saldır basıldığı anda, Ağır ve yetenekler parmak kalkınca (nişandan sonra) uygulanır.
static func _fires_on_release(kind: String) -> bool:
	return kind == "heavy" or kind.begins_with("skill")


func _update_held() -> void:
	block = _held.values().has("block")
	light_held = _held.values().has("light")
	light_aim = Vector2.ZERO
	preview_aim = Vector2.ZERO
	for finger: int in _aims:
		preview_aim = _aims[finger]
		if _held.get(finger) == "light":
			light_aim = _aims[finger]


func release_all() -> void:
	_stick_finger = -1
	_edit_finger = -1
	_fingers.clear()
	_held.clear()
	_pressed_at.clear()
	_aims.clear()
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
			_release(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif editing and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Bilgisayarda düzen fareyle de değiştirilebilir.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(0, event.position)
			else:
				_release(0, false)
		elif event is InputEventMouseMotion:
			_drag(0, event.position)


func _press(finger: int, at: Vector2) -> void:
	if editing:
		_edit_press(finger, at)
		return
	var screen := get_viewport_rect().size
	var kind := _button_at(at)
	if kind == "run":
		sprint = not sprint
	elif kind != "":
		_held[finger] = kind
		_pressed_at[finger] = at
		_update_held()
		if kind == "light" or kind == "dodge":
			action_pressed.emit(kind, Vector2.ZERO)
	elif _stick_finger < 0 and ((at.x < screen.x * 0.5 and at.y > screen.y * 0.3)
			or at.distance_to(button_center("stick")) <= _radius("stick")):
		_stick_finger = finger
		_origin = at
	elif at.y > screen.y * 0.2:
		_fingers[finger] = at
	queue_redraw()


## Parmağı kaldırmadan Saldır'dan Blok'a kaydırmak hemen blok yapar; geri kaydırınca saldırır.
func _slide(finger: int, at: Vector2) -> void:
	var kind := _button_at(at)
	var current: String = _held[finger]
	if kind == "block" and (current == "light" or current == "heavy"):
		_held[finger] = kind
		_aims.erase(finger)
	elif current == "block" and (kind == "light" or kind == "heavy"):
		_held[finger] = kind
		_pressed_at[finger] = button_center(kind)
		if kind == "light":
			action_pressed.emit(kind, Vector2.ZERO)
	elif _aims_by_drag(current):
		var aim := aim_value(at - (_pressed_at[finger] as Vector2))
		if aim == Vector2.ZERO:
			_aims.erase(finger)
		else:
			_aims[finger] = aim
	_update_held()
	queue_redraw()


func _drag(finger: int, at: Vector2) -> void:
	if editing:
		if finger == _edit_finger:
			layout = Layout.moved(layout, selected, at + _grab, get_viewport_rect().size)
			edit_changed.emit()
			queue_redraw()
	elif _held.has(finger):
		_slide(finger, at)
	elif finger == _stick_finger:
		move = stick_value(at - _origin, _radius("stick"))
		queue_redraw()
	elif _fingers.has(finger):
		var before := _spread()
		_fingers[finger] = at
		var after := _spread()
		if before > 10.0 and after > 10.0:
			zoom_requested.emit(before / after)


func _edit_press(finger: int, at: Vector2) -> void:
	var kind := _button_at(at)
	if kind == "" and at.distance_to(button_center("stick")) <= _radius("stick"):
		kind = "stick"
	# Boşluğa (veya araç çubuğuna) dokunmak seçimi bozmaz.
	if kind == "":
		return
	selected = kind
	_edit_finger = finger
	_grab = button_center(kind) - at
	edit_changed.emit()
	queue_redraw()


func _spread() -> float:
	if _fingers.size() != 2:
		return 0.0
	var points := _fingers.values()
	var first: Vector2 = points[0]
	return first.distance_to(points[1])


func _release(finger: int, canceled: bool) -> void:
	if finger == _edit_finger:
		_edit_finger = -1
	if finger == _stick_finger:
		_stick_finger = -1
		move = Vector2.ZERO
	var kind: String = _held.get(finger, "")
	var aim: Vector2 = _aims.get(finger, Vector2.ZERO)
	_fingers.erase(finger)
	_held.erase(finger)
	_pressed_at.erase(finger)
	_aims.erase(finger)
	_update_held()
	if not canceled and _fires_on_release(kind):
		action_pressed.emit(kind, aim)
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
		var share := clampf(left / float(fighter.cooldown_total(skills[index])), 0.0, 1.0)
		for i in 33:
			points.append(at + Vector2.UP.rotated(-TAU * share * i / 32.0) * radius)
		draw_colored_polygon(points, Color(0, 0, 0, 0.65))
		draw_arc(at, radius, 0.0, TAU, 48, Color(color, 0.35), 3.0, true)
		draw_string(font, at + Vector2(-radius, 11.0), "%d" % ceili(left), HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 32)
	else:
		draw_arc(at, radius, 0.0, TAU, 48, Color(color, 0.95), 4.0, true)
		draw_string(font, at + Vector2(-radius, 9.0), data["label"], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0,
			roundi(24.0 * radius / 62.0))


func _draw() -> void:
	var stick := _radius("stick")
	var center := _origin if _stick_finger >= 0 else button_center("stick")
	draw_circle(center, stick, Color(1, 1, 1, 0.08))
	draw_arc(center, stick, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_circle(center + move * stick, stick * 0.4, Color(0.9, 0.75, 0.5, 0.6))
	var font := get_theme_default_font()
	for kind: String in Layout.DEFAULT:
		if kind == "stick":
			continue
		var at := button_center(kind)
		var radius := _radius(kind)
		var down := _held.values().has(kind)
		if kind.begins_with("skill"):
			var index := int(kind.trim_prefix("skill")) - 1
			if index < skills.size():
				_draw_skill(index, at, radius, down)
			continue
		var fill := Color(0.8, 0.3, 0.2, 0.6) if down else Color(0.1, 0.08, 0.07, 0.4)
		if kind == "run" and sprint:
			fill = Color(0.9, 0.55, 0.2, 0.55)
		draw_circle(at, radius, fill)
		draw_arc(at, radius, 0.0, TAU, 48, Color(0.85, 0.7, 0.45, 0.65), 3.0, true)
		var size_px := roundi((34.0 if kind == "light" else 25.0) * Layout.scale_of(layout, kind))
		draw_string(font, at + Vector2(-radius, size_px * 0.36), Layout.DEFAULT[kind]["text"], HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size_px)
	# Nişan alınırken düğmenin üstünde yön çizgisi.
	for finger: int in _aims:
		var at := button_center(_held[finger])
		var tip: Vector2 = at + (_aims[finger] as Vector2) * _radius(_held[finger]) * 1.25
		draw_line(at, tip, Color(1.0, 0.85, 0.45, 0.9), 6.0, true)
		draw_circle(tip, 14.0, Color(1.0, 0.85, 0.45, 0.9))
	if editing and selected != "":
		draw_arc(button_center(selected), _radius(selected) + 8.0, 0.0, TAU, 64, Color(1.0, 0.9, 0.2), 6.0, true)
