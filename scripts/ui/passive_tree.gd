extends Control
## Pasif ağacın çizimi ve düğüm seçimi.

signal picked(node: String)

const Progression := preload("res://scripts/combat/progression.gd")
const Passives := preload("res://scripts/combat/passives.gd")
const RADIUS := 28.0
## Ağacın ortası, bu denetimin üstünden aşağıda.
const ORIGIN_Y := 180.0

var class_id := "warrior"
var character := {}
var selected := ""


func spot(node: String) -> Vector2:
	var at: Vector2 = Passives.DATA[node]["at"]
	return Vector2(size.x / 2.0, ORIGIN_Y) + at


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for node: String in Passives.DATA:
		if (event.position as Vector2).distance_to(spot(node)) <= RADIUS * 1.5:
			selected = node
			picked.emit(node)
			queue_redraw()
			accept_event()
			return


func _draw() -> void:
	for a: String in Passives.DATA:
		for b: String in Passives.DATA[a]["links"]:
			var both := Progression.has_passive(character, class_id, a) and Progression.has_passive(character, class_id, b)
			draw_line(spot(a), spot(b), Color(0.95, 0.75, 0.35) if both else Color(0.35, 0.33, 0.4), 5.0, true)
	var font := get_theme_default_font()
	for node: String in Passives.DATA:
		var data: Dictionary = Passives.DATA[node]
		var at := spot(node)
		var radius := RADIUS * (1.25 if data.get("big", false) else 1.0)
		var owned := Progression.has_passive(character, class_id, node)
		var open := Progression.can_take(character, class_id, node)
		draw_circle(at, radius, Color(0.75, 0.55, 0.2) if owned else Color(0.14, 0.12, 0.17))
		var rim := Color(1.0, 0.82, 0.45) if owned or open else Color(0.45, 0.42, 0.5)
		draw_arc(at, radius, 0.0, TAU, 40, rim, 4.0, true)
		if node == selected:
			draw_arc(at, radius + 7.0, 0.0, TAU, 48, Color(1.0, 1.0, 0.3), 4.0, true)
		var label_at := at + Vector2(-80.0, radius + 20.0)
		draw_string_outline(font, label_at, data["name"], HORIZONTAL_ALIGNMENT_CENTER, 160.0, 18, 6, Color.BLACK)
		draw_string(font, label_at, data["name"], HORIZONTAL_ALIGNMENT_CENTER, 160.0, 18,
			Color.WHITE if owned or open else Color(0.65, 0.62, 0.7))
