extends RefCounted
## Bir düşmanın karar mantığı. Sahneye bağlı değildir; birim testleriyle denetlenir.

## Fark ettikten sonra harekete geçmeden önceki tepki süresi.
const REACTION := 0.45
## Bu kadar süre görmezse peşini bırakır.
const FORGET_AFTER := 4.0
const HEARING := 4.0
## Görüş konisinin yarısı (derece).
const HALF_SIGHT := 70.0
## Sırasını bekleyen yakın dövüşçü bu uzaklıkta çevrede dolaşır.
const WAIT_RING := 3.4
## Uzaktan saldıran, oyuncu bundan yakınsa geri çekilir.
const TOO_CLOSE := 4.5
const FLEE_BELOW := 0.35
const FLEE_TIME := 1.6

var data: Dictionary
var aware := false
var reaction := 0.0
var cooldown := 0.6
var lost := 0.0
var circle_side := 1.0

var _flee := 0.0
var _fled := false
var _last_move := ""
var _rng := RandomNumberGenerator.new()


func _init(type_data: Dictionary, seed_value: int = 1) -> void:
	data = type_data
	_rng.seed = seed_value
	circle_side = 1.0 if seed_value % 2 == 0 else -1.0


func reset(start_aware: bool) -> void:
	aware = start_aware
	reaction = REACTION if start_aware else 0.0
	cooldown = _rng.randf_range(0.4, 1.4)
	lost = 0.0
	_flee = 0.0
	_fled = false


## Görme: menzil ve koni içinde, arada sütun yok. Duyma: çok yakın.
static func perceives(distance: float, angle_degrees: float, clear_line: bool, sight: float) -> bool:
	if distance <= HEARING:
		return true
	return clear_line and distance <= sight and absf(angle_degrees) <= HALF_SIGHT


func alert() -> void:
	if not aware:
		aware = true
		reaction = REACTION
	lost = 0.0


## info: distance, perceived, clear_line, free, can_attack, target_alive, health_ratio.
## Dönüş: {"action": ..., "move": ...}
func decide(delta: float, info: Dictionary) -> Dictionary:
	if not info["target_alive"]:
		aware = false
		return _order("patrol")
	# Fark ettikten sonra görüş konisi aranmaz: arada engel olmaması yeter.
	var tracking: bool = info["perceived"] or (aware and info["clear_line"] and info["distance"] <= float(data["sight"]) * 1.4)
	if tracking:
		alert()
	elif aware:
		lost += delta
		if lost > FORGET_AFTER:
			aware = false
	if not aware:
		return _order("patrol")
	if reaction > 0.0:
		reaction -= delta
		return _order("alert")
	if not info["free"]:
		return _order("hold")
	cooldown -= delta
	if not tracking and lost > 0.3:
		return _order("search")

	var distance: float = info["distance"]
	if data["flees"] and not _fled and info["health_ratio"] < FLEE_BELOW:
		_fled = true
		_flee = FLEE_TIME
	if _flee > 0.0:
		_flee -= delta
		return _order("retreat")

	if data["ranged"]:
		if distance < TOO_CLOSE:
			return _order("retreat")
		if distance > float(data["reach"]) or not info["clear_line"]:
			return _order("approach")
		if cooldown <= 0.0 and info["can_attack"]:
			return _attack()
		return _order("circle")

	if distance > float(data["reach"]):
		if info["can_attack"] or distance > WAIT_RING + 0.4:
			return _order("approach")
		return _order("circle")
	if info["can_attack"]:
		if cooldown <= 0.0:
			return _attack()
		return _order("hold")
	return _order("retreat")


func _order(action: String) -> Dictionary:
	return {"action": action, "move": ""}


func _attack() -> Dictionary:
	var moves: Array = data["moves"]
	var move: String = moves[_rng.randi() % moves.size()]
	# Ağır darbe art arda gelmez.
	if move == "smash" and _last_move == "smash":
		move = "cleave"
	_last_move = move
	cooldown = float(data["cooldown"]) * _rng.randf_range(0.8, 1.3)
	circle_side = 1.0 if _rng.randf() < 0.5 else -1.0
	return {"action": "attack", "move": move}
