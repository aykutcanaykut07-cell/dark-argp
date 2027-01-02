extends RefCounted
## Seviye, nitelikler, yetenek seviyesi, pasif ağaç kuralları ve karakter kaydı.
## Her sınıfın ayrı karakteri vardır.

const Classes := preload("res://scripts/combat/classes.gd")
const Passives := preload("res://scripts/combat/passives.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")

const PATH := "user://characters.json"
const MAX_LEVEL := 20
const ATTRIBUTES: Array[String] = ["str", "dex", "int"]
const ATTRIBUTE_NAMES := {"str": "Güç", "dex": "Çeviklik", "int": "Zeka"}
## Sınıfın ana niteliği ayrıca her puanda %2 hasar verir.
const MAIN := {"warrior": "str", "hunter": "dex", "mage": "int"}
const ATTRIBUTE_PER_LEVEL := 3
const MAIN_DAMAGE := 0.02
const SKILL_MAX := 5
const SKILL_DAMAGE := 0.15
const SKILL_COOLDOWN := 0.05
const MAX_COOLDOWN_CUT := 0.4
const MAX_COST_CUT := 0.6
## Düşman türü -> deneyim.
const XP := {"husk": 12, "raider": 18, "cultist": 20, "brute": 60}


## Bir sonraki seviye için gereken deneyim.
static func need(level: int) -> int:
	return 40 + 30 * (level - 1)


static func new_character(class_id: String) -> Dictionary:
	var skills := {}
	for id: String in Classes.DATA[class_id]["skills"]:
		skills[id] = 1
	return {"level": 1, "xp": 0, "str": 0, "dex": 0, "int": 0, "skills": skills, "passives": []}


static func _number(value: Variant, low: int, high: int) -> int:
	if (value is int or value is float) and is_finite(value):
		return clampi(int(value), low, high)
	return low


## Bozuk veya hileli kayıt: geçersiz dağıtım sıfırlanır, seviye korunur.
static func sanitize(input: Variant, class_id: String) -> Dictionary:
	var output := new_character(class_id)
	if not input is Dictionary:
		return output
	output["level"] = _number(input.get("level"), 1, MAX_LEVEL)
	output["xp"] = _number(input.get("xp"), 0, need(output["level"]) - 1)
	for id: String in ATTRIBUTES:
		output[id] = _number(input.get(id), 0, MAX_LEVEL * ATTRIBUTE_PER_LEVEL)
	var skills: Variant = input.get("skills")
	if skills is Dictionary:
		for id: String in output["skills"]:
			output["skills"][id] = _number(skills.get(id), 1, SKILL_MAX)
	var passives: Variant = input.get("passives")
	if passives is Array:
		# Yalnız kökten bağlantıyla ulaşılabilen düğümler geri alınır.
		var waiting: Array = passives.filter(func(node: Variant) -> bool: return node is String and Passives.DATA.has(node))
		var found := true
		while found:
			found = false
			for node: String in waiting.duplicate():
				waiting.erase(node)
				if _reachable(output, class_id, node):
					output["passives"].append(node)
					found = true
				elif not output["passives"].has(node):
					waiting.append(node)
	var left := points(output)
	if left["attribute"] < 0:
		for id: String in ATTRIBUTES:
			output[id] = 0
	if left["skill"] < 0:
		for id: String in output["skills"]:
			output["skills"][id] = 1
	if left["passive"] < 0:
		output["passives"] = []
	return output


## Harcanmamış puanlar.
static func points(character: Dictionary) -> Dictionary:
	var gained: int = character["level"] - 1
	var raised := 0
	for id: String in character["skills"]:
		raised += character["skills"][id] - 1
	return {
		"attribute": gained * ATTRIBUTE_PER_LEVEL - character["str"] - character["dex"] - character["int"],
		"skill": gained - raised,
		"passive": gained - character["passives"].size(),
	}


static func unspent(character: Dictionary) -> int:
	var left := points(character)
	return left["attribute"] + left["skill"] + left["passive"]


## Deneyim ekler; kazanılan seviye sayısını döndürür.
static func add_xp(character: Dictionary, amount: int) -> int:
	var gained := 0
	if character["level"] >= MAX_LEVEL:
		return 0
	character["xp"] += amount
	while character["level"] < MAX_LEVEL and character["xp"] >= need(character["level"]):
		character["xp"] -= need(character["level"])
		character["level"] += 1
		gained += 1
	if character["level"] >= MAX_LEVEL:
		character["xp"] = 0
	return gained


static func spend_attribute(character: Dictionary, id: String) -> bool:
	if not ATTRIBUTES.has(id) or points(character)["attribute"] <= 0:
		return false
	character[id] += 1
	return true


static func raise_skill(character: Dictionary, id: String) -> bool:
	if not character["skills"].has(id) or points(character)["skill"] <= 0 or character["skills"][id] >= SKILL_MAX:
		return false
	character["skills"][id] += 1
	return true


static func has_passive(character: Dictionary, class_id: String, node: String) -> bool:
	return node == Passives.ROOTS[class_id] or character["passives"].has(node)


static func _reachable(character: Dictionary, class_id: String, node: String) -> bool:
	if has_passive(character, class_id, node):
		return false
	for other: String in Passives.DATA:
		if has_passive(character, class_id, other) and Passives.linked(node, other):
			return true
	return false


static func can_take(character: Dictionary, class_id: String, node: String) -> bool:
	return Passives.DATA.has(node) and points(character)["passive"] > 0 and _reachable(character, class_id, node)


static func take_passive(character: Dictionary, class_id: String, node: String) -> bool:
	if not can_take(character, class_id, node):
		return false
	character["passives"].append(node)
	return true


## Puanlar geri verilir; seviye ve deneyim kalır.
static func reset(character: Dictionary) -> void:
	for id: String in ATTRIBUTES:
		character[id] = 0
	for id: String in character["skills"]:
		character["skills"][id] = 1
	character["passives"] = []


## Savaşta kullanılan toplam değerler.
static func compute(character: Dictionary, class_id: String) -> Dictionary:
	var stats := {"health": 0.0, "stamina": 0.0, "damage": 0.0, "element": 0.0, "crit": 0.0, "crit_mult": 0.0,
		"cooldown": 0.0, "regen": 0.0, "block": 0.0, "dodge": 0.0, "life_kill": 0.0}
	stats["health"] += 4.0 * character["str"]
	stats["stamina"] += 1.5 * character["dex"]
	stats["crit"] += 0.004 * character["dex"]
	stats["element"] += 0.01 * character["int"]
	stats["cooldown"] += 0.005 * character["int"]
	stats["damage"] += MAIN_DAMAGE * character[MAIN[class_id]]
	# Bedava kök düğümün etkisi yoktur: yeni karakter eskisi gibi oynar.
	for node: String in character["passives"]:
		var effect: Dictionary = Passives.DATA[node]["effect"]
		for key: String in effect:
			stats[key] += effect[key]
	stats["cooldown"] = minf(stats["cooldown"], MAX_COOLDOWN_CUT)
	stats["block"] = minf(stats["block"], MAX_COST_CUT)
	stats["dodge"] = minf(stats["dodge"], MAX_COST_CUT)
	stats["skills"] = character["skills"].duplicate()
	return stats


static func damage_factor(stats: Dictionary, move: String) -> float:
	var factor: float = 1.0 + stats["damage"]
	if Rules.MOVES[move].has("element"):
		factor += stats["element"]
	factor += SKILL_DAMAGE * (int(stats["skills"].get(move, 1)) - 1)
	return factor


static func cooldown_scale(stats: Dictionary, skill: String) -> float:
	return (1.0 - stats["cooldown"]) * (1.0 - SKILL_COOLDOWN * (int(stats["skills"].get(skill, 1)) - 1))


static func load_character(class_id: String) -> Dictionary:
	return sanitize(SaveStore.new(PATH).load_data({}).get(class_id), class_id)


static func save_character(class_id: String, character: Dictionary) -> Error:
	var store := SaveStore.new(PATH)
	var stored := store.load_data({})
	stored[class_id] = character
	return store.save(stored)
