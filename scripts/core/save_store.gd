extends RefCounted
## Sürümlü ve yedekli JSON kayıt.
## Önce geçici dosyaya yazar, sağlam eski dosyayı yedekler, sonra yer değiştirir.

const VERSION := 1

var path: String


func _init(file_path: String) -> void:
	path = file_path


func save(data: Dictionary) -> Error:
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "data": data}))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return write_error
	# Bozuk bir dosya, sağlam yedeğin üstüne kopyalanmaz.
	if _read(path) != null:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp_path, path)


func load_data(defaults: Dictionary) -> Dictionary:
	var result := defaults.duplicate(true)
	var stored: Variant = _read(path)
	if stored == null:
		stored = _read(path + ".bak")
	if stored != null:
		result.merge(stored, true)
	return result


func _read(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return null
	var root: Variant = json.data
	if root is Dictionary and root.get("data") is Dictionary:
		return root["data"]
	return null
