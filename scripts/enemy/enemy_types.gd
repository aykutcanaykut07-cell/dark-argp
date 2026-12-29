extends RefCounted
## Küllenmişler: düşman türlerinin sayıları. mesh: ashen.gltf içindeki kıyafet.

## cloth: kıyafet dokusu koyu olduğu için 1'in üstündeki çarpanlar türleri ayırt ettirir.
## element: hasar türüne göre çarpan (1'den büyük: zayıf, küçük: dirençli).
const DATA := {
	"husk": {
		"name": "Sürüklenen", "mesh": "husk", "health": 45.0, "speed": 1.25, "scale": 1.0,
		"walk": "Zombie_Walk_Fwd", "idle": "Zombie_Idle", "stride": 1.0, "weapon": "",
		"moves": ["claw"], "reach": 1.35, "cooldown": 1.4, "sight": 9.0, "poise": "none",
		"ranged": false, "flees": false,
		"element": {"fire": 1.4},
		"cloth": Color(1.6, 1.65, 1.4), "skin": Color(0.72, 0.9, 0.85), "eyes": Color(0.75, 1.0, 0.55),
	},
	"raider": {
		"name": "Yağmacı", "mesh": "raider", "health": 90.0, "speed": 3.2, "scale": 1.0,
		"walk": "Jog_Fwd", "idle": "Idle", "stride": 4.6, "weapon": "axe",
		"moves": ["cleaver", "hook"], "reach": 1.7, "cooldown": 1.7, "sight": 10.0, "poise": "attack",
		"ranged": false, "flees": true,
		"element": {"lightning": 1.4},
		"cloth": Color(1.7, 1.1, 0.65), "skin": Color(0.85, 0.82, 0.85), "eyes": Color(1.0, 0.45, 0.1),
	},
	"cultist": {
		"name": "Tarikatçı", "mesh": "cultist", "health": 55.0, "speed": 2.4, "scale": 1.0,
		"walk": "Jog_Fwd", "idle": "Idle", "stride": 4.6, "weapon": "",
		"moves": ["cast"], "reach": 9.0, "cooldown": 2.6, "sight": 12.0, "poise": "none",
		"ranged": true, "flees": false,
		"element": {"ice": 1.4, "lightning": 0.6},
		"cloth": Color(1.05, 0.75, 1.8), "skin": Color(0.8, 0.82, 0.95), "eyes": Color(1.0, 0.3, 0.9),
	},
	"brute": {
		"name": "Cellat", "mesh": "brute", "health": 230.0, "speed": 1.8, "scale": 1.28,
		"walk": "Walk", "idle": "Idle", "stride": 1.3, "weapon": "great_axe",
		"moves": ["cleave", "smash"], "reach": 2.3, "cooldown": 2.0, "sight": 11.0, "poise": "full",
		"ranged": false, "flees": false,
		"element": {"lightning": 1.4, "ice": 0.6},
		"cloth": Color(1.5, 0.6, 0.5), "skin": Color(0.78, 0.68, 0.68), "eyes": Color(1.0, 0.12, 0.05),
	},
}

## Hafif vuruş dışındakiler dirençli düşmanı da sarsar.
const HEAVY_MOVES: Array[String] = ["heavy", "counter", "light3", "ember", "frost", "bolt",
	"orb", "mage_counter", "meteor", "nova", "chain", "knife_heavy", "knife_counter", "fan", "frost_knife", "fire_knife"]


## Bu saldırı düşmanın eylemini kesmeden mi geçer?
static func resists(poise: String, attacking: bool, move: String) -> bool:
	if poise == "none":
		return false
	if move in HEAVY_MOVES:
		# Cellat ağır darbesini indirirken hiçbir vuruşla durmaz.
		return false
	return poise == "full" or attacking
