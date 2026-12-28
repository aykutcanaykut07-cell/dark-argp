extends RefCounted
## Bir savaşçının durumu: can, dayanıklılık, saldırı/kaçınma/blok zamanlaması.

const Rules := preload("res://scripts/combat/combat_rules.gd")

var max_health := 100.0
var health := 100.0
var max_stamina := 100.0
var stamina := 100.0
var state := &"free"
var move := ""
var time := 0.0
## Her yeni eylemde artar: görsel katman animasyonu yeniden başlatır.
var serial := 0
## Her saldırıda artar: bir savuruş aynı hedefe bir kez vurur.
var swing := 0
var block_held := false
var counter_left := 0.0
## Düşmanlar yeniden doğmaz.
var respawns := true
## Darbe alınca sersemleme süresi.
var hurt_time := Rules.HURT_TIME

var _queued := ""
var _rest := 99.0
var _since_block := 99.0
var _hurt_time := Rules.HURT_TIME
var _chain := ""
var _chain_left := 0.0


func _init(health_points: float = 100.0) -> void:
	max_health = health_points
	health = health_points


func _enter(next: StringName) -> void:
	state = next
	time = 0.0
	serial += 1


func _spend(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina -= cost
	if cost > 0.0:
		_rest = 0.0
	return true


func start_move(id: String) -> bool:
	if not _spend(Rules.MOVES[id]["stamina"]):
		return false
	move = id
	swing += 1
	_queued = ""
	_chain_left = 0.0
	_enter(&"attack")
	return true


func _move() -> Dictionary:
	return Rules.MOVES[move]


## Vuruş indikten kısa süre sonra hareketle kesilir: vur-kaç yapılabilir.
func cancel_for_movement() -> void:
	if state != &"attack" or _queued != "":
		return
	var data := _move()
	var from: float = data["chain_from"] if data["chain_from"] < 10.0 else data["hit_end"] + 0.12
	if time >= from:
		_chain = data["next"]
		_chain_left = Rules.CHAIN_MEMORY if move != "heavy" else 0.0
		_enter(&"free")


## Saldırı düğmesi basılı tutulurken yeni vuruş istenebilir mi?
func ready_for_attack() -> bool:
	return state == &"free" or (state == &"attack" and time >= _move()["chain_from"])


## Yeni karşılaşma için sıfırlar.
func revive() -> void:
	health = max_health
	stamina = max_stamina
	counter_left = 0.0
	_queued = ""
	_chain_left = 0.0
	_enter(&"free")


## kind: "light" veya "heavy".
func request_attack(kind: String) -> void:
	if state == &"dead" or state == &"hurt":
		return
	if kind == "light" and counter_left > 0.0:
		counter_left = 0.0
		start_move("counter")
		return
	if state == &"free" or state == &"block":
		var first := _chain if _chain_left > 0.0 else "light1"
		start_move(first if kind == "light" else "heavy")
	elif state == &"attack" and time >= _move()["chain_from"]:
		start_move(_move()["next"] if kind == "light" else "heavy")
	else:
		_queued = kind


func request_dodge() -> void:
	if state == &"dead" or state == &"dodge":
		return
	# Darbe sırasında basılan yuvarlanma kaybolmaz; toparlanınca yapılır.
	if state == &"hurt":
		_queued = "dodge"
		return
	# Vuruş anı bitmeden saldırı yarıda kesilmez; istek bekletilir.
	if state == &"attack" and time < _move()["hit_end"]:
		_queued = "dodge"
		return
	if _spend(Rules.DODGE_COST):
		_queued = ""
		_enter(&"dodge")


func set_block(held: bool) -> void:
	var pressed := held and not block_held
	block_held = held
	# Blok tuşuna basmak saldırıyı hangi anda olursa olsun keser.
	if pressed and state == &"attack":
		_queued = ""
		_start_block()


func _start_block() -> void:
	var rested := _since_block >= Rules.PARRY_COOLDOWN
	_enter(&"block")
	if not rested:
		time = Rules.PARRY_WINDOW + 0.01


func hit_active() -> bool:
	if state != &"attack":
		return false
	return time >= _move()["hit_start"] and time <= _move()["hit_end"]


## Saldırı hazırlığı: rakibe uyarı göstermek için.
func winding_up() -> bool:
	return state == &"attack" and time < _move()["hit_start"]


func stagger(seconds: float) -> void:
	if state == &"dead":
		return
	if _queued != "dodge":
		_queued = ""
	_hurt_time = seconds
	_enter(&"hurt")


## Gelen vuruş. Sonuç: "dodged", "parried", "blocked", "hit", "dead" veya "ignored".
func receive(amount: float, from_front: bool, interrupts: bool = true, blockable: bool = true) -> String:
	if state == &"dead":
		return "ignored"
	if state == &"dodge" and time >= Rules.DODGE_SAFE_FROM and time <= Rules.DODGE_SAFE_TO:
		return "dodged"
	if state == &"block" and from_front and blockable:
		if time <= Rules.PARRY_WINDOW:
			counter_left = Rules.COUNTER_TIME
			return "parried"
		if _spend(Rules.BLOCK_COST):
			health = maxf(health - roundf(amount * Rules.BLOCK_CHIP), 0.0)
			if health > 0.0:
				return "blocked"
			_enter(&"dead")
			return "dead"
		stamina = 0.0
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_queued = ""
		_enter(&"dead")
		return "dead"
	if interrupts:
		stagger(hurt_time)
	return "hit"


func update(delta: float) -> void:
	time += delta
	_rest += delta
	counter_left = maxf(counter_left - delta, 0.0)
	_chain_left = maxf(_chain_left - delta, 0.0)
	if state != &"block":
		_since_block += delta
	if _rest >= Rules.STAMINA_DELAY:
		var rate := Rules.STAMINA_REGEN_BLOCKING if state == &"block" else Rules.STAMINA_REGEN
		stamina = minf(stamina + rate * delta, max_stamina)

	match state:
		&"attack":
			var data := _move()
			if _queued == "dodge" and time >= data["hit_end"]:
				_queued = ""
				request_dodge()
			elif _queued != "" and _queued != "dodge" and time >= data["chain_from"]:
				start_move(data["next"] if _queued == "light" else "heavy")
			elif block_held and time >= data["chain_from"]:
				_start_block()
			elif time >= data["end"]:
				var queued := _queued
				_queued = ""
				_enter(&"free")
				if queued == "light" or queued == "heavy":
					request_attack(queued)
		&"dodge":
			if time >= Rules.DODGE_TIME:
				var queued := _queued
				_queued = ""
				_enter(&"free")
				if queued == "light" or queued == "heavy":
					request_attack(queued)
		&"block":
			if not block_held:
				_since_block = 0.0
				_enter(&"free")
		&"hurt":
			if time >= _hurt_time:
				_hurt_time = hurt_time
				var queued := _queued
				_queued = ""
				_enter(&"free")
				if queued == "dodge":
					request_dodge()
		&"dead":
			if respawns and time >= Rules.RESPAWN_TIME:
				health = max_health
				stamina = max_stamina
				_enter(&"free")
		&"free":
			if block_held:
				_start_block()
