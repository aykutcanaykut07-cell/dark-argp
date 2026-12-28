extends Node3D
## Dalgalar: düşmanları baştan kurar, sırayla sahaya çıkarır, saldırı sırasını yönetir.
## Savaş ortasında yeni model yüklenmediği için takılma olmaz.

const Enemy := preload("res://scripts/game/enemy.gd")
const NavGrid := preload("res://scripts/enemy/nav_grid.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
## Her dalga: [tür, x, z].
const WAVES := [
	[["husk", -12.0, -6.0], ["husk", -6.0, -12.5], ["husk", 11.0, -11.0], ["raider", -12.0, -12.0]],
	[["husk", -12.0, 3.0], ["husk", 3.0, -12.0], ["raider", -10.0, -10.0], ["cultist", -12.0, -5.0]],
	[["brute", -10.0, -10.0], ["cultist", 4.0, -12.0], ["husk", -12.0, 4.0], ["husk", -3.0, 12.0]],
]
## Aynı anda en çok bu kadar yakın dövüşçü saldırır.
const MELEE_AT_ONCE := 2
const CALM := 3.0
const VICTORY := 9.0
const ALARM_RANGE := 8.0
const HEAL_BETWEEN := 40.0

var player: CharacterBody3D
var fx: Node3D
## Bütün dalgaların düşmanları (sahada olmayanlar gizlidir).
var enemies: Array[CharacterBody3D] = []
var wave := 0
var message := ""

var _waves: Array = []
var _message_left := 0.0
var _between := 0.0
var _player_down := false


func _ready() -> void:
	var nav := NavGrid.new(Kit.obstacles(true), Kit.obstacles(false))
	var number := 0
	for entries: Array in WAVES:
		var group: Array[CharacterBody3D] = []
		for entry: Array in entries:
			var enemy := Enemy.new()
			number += 1
			enemy.setup(entry[0], number * 7 + 3)
			enemy.nav = nav
			enemy.target = player
			enemy.squad = self
			add_child(enemy)
			group.append(enemy)
			enemies.append(enemy)
		_waves.append(group)
	start_wave(0, false)


func start_wave(index: int, aware: bool) -> void:
	wave = index
	_between = 0.0
	for enemy in enemies:
		enemy.deactivate()
	var entries: Array = WAVES[index]
	for i in entries.size():
		var at := Vector3(entries[i][1], 0.0, entries[i][2])
		_waves[index][i].activate(at, aware)
		if fx and aware:
			fx.sparks(at + Vector3(0, 1.0, 0), Color(0.6, 0.3, 0.9))
	announce("Dalga %d / %d" % [index + 1, WAVES.size()], 2.5)


func current() -> Array:
	return _waves[wave]


func alive_count() -> int:
	var count := 0
	for enemy: CharacterBody3D in _waves[wave]:
		if enemy.alive():
			count += 1
	return count


func announce(text: String, seconds: float) -> void:
	message = text
	_message_left = seconds


## Yakın dövüşçüler ikişer ikişer, büyücüler tek tek saldırır; aynı anda başlamazlar.
func may_attack(asker: CharacterBody3D) -> bool:
	var ranged: bool = asker.data["ranged"]
	var busy := 0
	for enemy: CharacterBody3D in _waves[wave]:
		if enemy == asker or not enemy.alive() or enemy.fighter.state != &"attack":
			continue
		if enemy.data["ranged"] != ranged:
			continue
		if enemy.fighter.time < 0.4:
			return false
		busy += 1
	return busy < (1 if ranged else MELEE_AT_ONCE)


## Fark eden, yakınındakileri de uyarır.
func raise_alarm(source: CharacterBody3D) -> void:
	for enemy: CharacterBody3D in _waves[wave]:
		if enemy != source and enemy.alive() and enemy.position.distance_to(source.position) < ALARM_RANGE:
			enemy.brain.alert()


func _physics_process(delta: float) -> void:
	_message_left -= delta
	if _message_left <= 0.0:
		message = ""
	if player.fighter.state == &"dead":
		_player_down = true
		return
	if _player_down:
		# Yenilince aynı dalga baştan başlar.
		_player_down = false
		start_wave(wave, false)
		return
	if alive_count() > 0:
		return
	var last := wave == WAVES.size() - 1
	if _between == 0.0:
		player.fighter.health = minf(player.fighter.health + HEAL_BETWEEN, player.fighter.max_health)
		if last:
			announce("ZAFER", VICTORY)
	_between += delta
	if last and _between >= VICTORY:
		start_wave(0, false)
	elif not last and _between >= CALM:
		start_wave(wave + 1, true)
