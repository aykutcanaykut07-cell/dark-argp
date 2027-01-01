extends RefCounted
## Dokunmatik kontrollerin yeri ve boyutu. Joystick sol alttan, düğmeler sağ alttan ölçülür.
## Kayıt biçimi: kimlik -> [x, y, ölçek]. Kayıtta olmayan kontrol varsayılan yerindedir.

const DEFAULT := {
	"stick": {"offset": Vector2(220, 170), "radius": 110.0, "text": "Joystick"},
	"light": {"offset": Vector2(165, 165), "radius": 100.0, "text": "Saldır"},
	"block": {"offset": Vector2(165, 375), "radius": 66.0, "text": "Blok"},
	"skill1": {"offset": Vector2(375, 130), "radius": 62.0, "text": "Yetenek 1"},
	"skill2": {"offset": Vector2(325, 290), "radius": 62.0, "text": "Yetenek 2"},
	"skill3": {"offset": Vector2(480, 270), "radius": 62.0, "text": "Yetenek 3"},
	"dodge": {"offset": Vector2(525, 95), "radius": 70.0, "text": "Yuvarlan"},
	"heavy": {"offset": Vector2(300, 455), "radius": 60.0, "text": "Ağır"},
	"run": {"offset": Vector2(150, 545), "radius": 54.0, "text": "Koş"},
}
const MIN_SCALE := 0.7
const MAX_SCALE := 1.5
const SCALE_STEP := 0.1
const MAX_OFFSET := 3000.0


static func scale_of(layout: Dictionary, id: String) -> float:
	return layout[id][2] if layout.has(id) else 1.0


static func radius(layout: Dictionary, id: String) -> float:
	return DEFAULT[id]["radius"] * scale_of(layout, id)


static func _offset(layout: Dictionary, id: String) -> Vector2:
	if layout.has(id):
		return Vector2(layout[id][0], layout[id][1])
	return DEFAULT[id]["offset"]


## Ekrandaki merkez. Küçük ekranda da düğme dışarıda kalmaz.
static func center(layout: Dictionary, id: String, screen: Vector2) -> Vector2:
	var offset := _offset(layout, id)
	var at := Vector2(offset.x, screen.y - offset.y) if id == "stick" else screen - offset
	return _inside(at, radius(layout, id), screen)


static func _inside(at: Vector2, margin: float, screen: Vector2) -> Vector2:
	return Vector2(clampf(at.x, margin, maxf(screen.x - margin, margin)),
		clampf(at.y, margin, maxf(screen.y - margin, margin)))


## Kontrol "at" noktasına taşınmış yeni düzen.
static func moved(layout: Dictionary, id: String, at: Vector2, screen: Vector2) -> Dictionary:
	var spot := _inside(at, radius(layout, id), screen)
	var offset := Vector2(spot.x, screen.y - spot.y) if id == "stick" else screen - spot
	var next := layout.duplicate(true)
	next[id] = [offset.x, offset.y, scale_of(layout, id)]
	return next


## Kontrol bir adım büyütülmüş (+1) veya küçültülmüş (-1) yeni düzen.
static func scaled(layout: Dictionary, id: String, step: int) -> Dictionary:
	var offset := _offset(layout, id)
	var next := layout.duplicate(true)
	var size := clampf(snappedf(scale_of(layout, id) + step * SCALE_STEP, SCALE_STEP), MIN_SCALE, MAX_SCALE)
	next[id] = [offset.x, offset.y, size]
	return next


static func sanitize(input: Variant) -> Dictionary:
	var output := {}
	if not input is Dictionary:
		return output
	for id: String in DEFAULT:
		var entry: Variant = (input as Dictionary).get(id)
		if not entry is Array or (entry as Array).size() != 3:
			continue
		var valid: bool = (entry as Array).all(func(value: Variant) -> bool:
			return (value is float or value is int) and is_finite(value))
		if valid:
			output[id] = [clampf(entry[0], 0.0, MAX_OFFSET), clampf(entry[1], 0.0, MAX_OFFSET),
				clampf(entry[2], MIN_SCALE, MAX_SCALE)]
	return output


## Sınıf başına yetenek yuvası sırası: 0, 1, 2'nin bir dizilişi.
static func sanitize_slots(input: Variant) -> Dictionary:
	var output := {}
	if not input is Dictionary:
		return output
	for id: Variant in input:
		var order: Variant = input[id]
		if not id is String or not order is Array or (order as Array).size() != 3:
			continue
		var numbers: Array[int] = []
		for value: Variant in order:
			if (value is float or value is int) and [0.0, 1.0, 2.0].has(float(value)) and not numbers.has(int(value)):
				numbers.append(int(value))
		if numbers.size() == 3:
			output[id] = numbers
	return output


static func ordered(skills: Array, order: Array) -> Array:
	return order.map(func(index: int) -> String: return skills[index]) if order.size() == skills.size() else skills
