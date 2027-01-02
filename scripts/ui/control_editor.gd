extends Control
## Kontrol düzeni ekranı: sürükleyerek taşıma, boyut, yetenek yuvası değiştirme.

signal closed

const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Layout := preload("res://scripts/core/control_layout.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Skills := preload("res://scripts/combat/skills.gd")

var controls: TouchControls
var _class_id := "warrior"
var _order: Array = [0, 1, 2]
var _info: Label
var _swap: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.09, 0.08, 0.11)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_class_id = Settings.values["class"]
	_order = (Settings.values["slots"] as Dictionary).get(_class_id, [0, 1, 2]).duplicate()
	controls = TouchControls.new()
	controls.editing = true
	controls.layout = (Settings.values["controls"] as Dictionary).duplicate(true)
	controls.edit_changed.connect(_refresh)
	add_child(controls)

	var column := VBoxContainer.new()
	column.position = Vector2(80, 16)
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_button(row, "Küçült", _resize.bind(-1))
	_button(row, "Büyüt", _resize.bind(1))
	_swap = _button(row, "Yetenek değiştir", _swap_skill)
	_button(row, "Varsayılan", _reset)
	_button(row, "Bitti", close)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 24)
	column.add_child(_info)
	_refresh()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 64)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _resize(step: int) -> void:
	if controls.selected == "":
		return
	controls.layout = Layout.scaled(controls.layout, controls.selected, step)
	_refresh()


func _swap_skill() -> void:
	if not controls.selected.begins_with("skill"):
		return
	var index := int(controls.selected.trim_prefix("skill")) - 1
	var other := (index + 1) % _order.size()
	var kept: int = _order[index]
	_order[index] = _order[other]
	_order[other] = kept
	_refresh()


func _reset() -> void:
	controls.layout = {}
	_order = [0, 1, 2]
	_refresh()


func _refresh() -> void:
	controls.skills = Layout.ordered(Classes.DATA[_class_id]["skills"], _order)
	controls.queue_redraw()
	var id := controls.selected
	_swap.disabled = not id.begins_with("skill")
	if id == "":
		_info.text = "Taşımak için sürükle. Boyut için önce bir kontrole dokun."
		return
	var label: String = Layout.DEFAULT[id]["text"]
	if id.begins_with("skill"):
		label += " (%s)" % Skills.DATA[controls.skills[int(id.trim_prefix("skill")) - 1]]["name"]
	_info.text = "Seçili: %s | boyut %%%d" % [label, roundi(Layout.scale_of(controls.layout, id) * 100.0)]


## Düzen kaydedilir ve ekran kapanır.
func close() -> void:
	var slots: Dictionary = (Settings.values["slots"] as Dictionary).duplicate(true)
	slots[_class_id] = _order
	Settings.set_value("controls", controls.layout)
	Settings.set_value("slots", slots)
	closed.emit()
	queue_free()
