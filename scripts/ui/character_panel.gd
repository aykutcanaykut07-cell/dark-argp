extends Control
## Karakter ekranı: nitelikler, yetenek seviyeleri ve pasif ağaç. Her değişiklik hemen kaydedilir.

signal closed

const Classes := preload("res://scripts/combat/classes.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Progression := preload("res://scripts/combat/progression.gd")
const Passives := preload("res://scripts/combat/passives.gd")
const PassiveTree := preload("res://scripts/ui/passive_tree.gd")
const PAGES: Array[String] = ["Nitelikler", "Yetenekler", "Pasif ağaç"]
const ATTRIBUTE_HELP := {"str": "+4 can", "dex": "+1,5 dayanıklılık, +%0,4 kritik", "int": "+%1 element hasarı, %0,5 kısa bekleme"}

var class_id := "warrior"
var character := {}
var page := 0
var tree: PassiveTree

var _column: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.09, 0.97)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.offset_top = 14.0
	_column.offset_bottom = -10.0
	_column.add_theme_constant_override("separation", 12)
	add_child(_column)
	_rebuild()


func _rebuild() -> void:
	tree = null
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var tabs := _row()
	for i in PAGES.size():
		var tab := _button(tabs, PAGES[i], 210, show_page.bind(i))
		tab.disabled = i == page
	_button(tabs, "Puanları sıfırla", 230, reset)
	_button(tabs, "Kapat", 170, close)
	var left := Progression.points(character)
	var level: int = character["level"]
	var experience := "en yüksek seviye" if level >= Progression.MAX_LEVEL \
		else "deneyim %d / %d" % [character["xp"], Progression.need(level)]
	_label(_column, "%s  •  Seviye %d  •  %s  •  boş puan: nitelik %d, yetenek %d, pasif %d" % [
		Classes.DATA[class_id]["name"], level, experience, left["attribute"], left["skill"], left["passive"]], 24)
	match page:
		0: _attribute_page(left["attribute"])
		1: _skill_page(left["skill"])
		2: _tree_page()


func _attribute_page(free: int) -> void:
	for id: String in Progression.ATTRIBUTES:
		var row := _row()
		_label(row, "%s: %d" % [Progression.ATTRIBUTE_NAMES[id], character[id]], 30, 240)
		var help: String = ATTRIBUTE_HELP[id]
		if Progression.MAIN[class_id] == id:
			help += ", +%2 hasar (ana nitelik)"
		_label(row, help, 22, 640)
		_button(row, "+1", 110, spend.bind(id, 1)).disabled = free <= 0
		_button(row, "+5", 110, spend.bind(id, 5)).disabled = free <= 0
	var stats := Progression.compute(character, class_id)
	_label(_column, "Can %d  •  Dayanıklılık %d  •  Hasar +%%%d  •  Element +%%%d  •  Kritik %%%d  •  Bekleme -%%%d" % [
		int(Classes.DATA[class_id]["health"] + stats["health"]), int(100.0 + stats["stamina"]),
		roundi(stats["damage"] * 100.0), roundi(stats["element"] * 100.0),
		roundi((0.15 + stats["crit"]) * 100.0), roundi(stats["cooldown"] * 100.0)], 24)


func _skill_page(free: int) -> void:
	var stats := Progression.compute(character, class_id)
	for id: String in Classes.DATA[class_id]["skills"]:
		var rank: int = character["skills"][id]
		var row := _row()
		_label(row, "%s  %d/%d" % [Skills.DATA[id]["name"], rank, Progression.SKILL_MAX], 28, 390)
		var wait: float = Skills.DATA[id]["cooldown"] * Progression.cooldown_scale(stats, id)
		_label(row, "Yetenek hasarı +%%%d  •  bekleme %.1f sn" % [
			roundi(Progression.SKILL_DAMAGE * (rank - 1) * 100.0), wait], 22, 520)
		_button(row, "Yükselt", 170, raise.bind(id)).disabled = free <= 0 or rank >= Progression.SKILL_MAX
	_label(_column, "Her seviye: yetenek hasarı +%15, bekleme -%5.", 22)


func _tree_page() -> void:
	tree = PassiveTree.new()
	tree.class_id = class_id
	tree.character = character
	tree.custom_minimum_size = Vector2(0, 470)
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(tree)
	var row := _row()
	var info := _label(row, "Bir düğüme dokun.", 22, 700)
	var take_button := _button(row, "Al", 170, take)
	take_button.disabled = true
	tree.picked.connect(func(node: String) -> void:
		var data: Dictionary = Passives.DATA[node]
		var owned := Progression.has_passive(character, class_id, node)
		var effect := Passives.effect_text(data["effect"])
		if node == Passives.ROOTS[class_id]:
			effect = "başlangıç noktan"
		info.text = "%s: %s%s" % [data["name"], effect, " (alındı)" if owned else ""]
		take_button.disabled = not Progression.can_take(character, class_id, node))


func show_page(index: int) -> void:
	page = index
	_rebuild()


func spend(id: String, times: int) -> void:
	for i in times:
		Progression.spend_attribute(character, id)
	_apply()


func raise(id: String) -> void:
	Progression.raise_skill(character, id)
	_apply()


func take() -> void:
	if tree and Progression.take_passive(character, class_id, tree.selected):
		_apply()


func reset() -> void:
	Progression.reset(character)
	_apply()


func _apply() -> void:
	var error := Progression.save_character(class_id, character)
	if error != OK:
		push_warning("Karakter kaydedilemedi: %s" % error_string(error))
	_rebuild()


func close() -> void:
	closed.emit()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_column.add_child(row)
	return row


func _label(parent: Node, text: String, size_px: int, width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = width
	if width <= 0.0:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_px)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, width: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, 62)
	button.add_theme_font_size_override("font_size", 24)
	# Ekran yeniden kurulurken basılan düğme silinir: eylem tıklama bittikten sonra çalışır.
	button.pressed.connect(action, CONNECT_DEFERRED)
	parent.add_child(button)
	return button
