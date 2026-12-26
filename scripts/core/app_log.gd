extends Node
## Uygulama günlüğü: son satırları bellekte tutar ve dosyaya yazar.

const PATH := "user://app.log"
const MAX_LINES := 200

var lines: PackedStringArray = []


func info(message: String) -> void:
	_add("BILGI", message)


func warn(message: String) -> void:
	_add("UYARI", message)


func _add(level: String, message: String) -> void:
	var line := "%s [%s] %s" % [Time.get_datetime_string_from_system(), level, message]
	lines.append(line)
	if lines.size() > MAX_LINES:
		lines.remove_at(0)
	print(line)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines))
