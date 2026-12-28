extends Node3D
## Savuruşların ve ateş toplarının kime değdiğini hesaplar; yazı, kıvılcım ve sayaçlar.

const Fx := preload("res://scripts/game/combat_fx.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Projectiles := preload("res://scripts/game/projectiles.gd")

var player: CharacterBody3D
## Antrenman hedefi veya dalga düşmanları.
var targets: Array[CharacterBody3D] = []
var camera: Camera3D

## Raporda gösterilen sayaçlar.
var hits := 0
var crits := 0
var kills := 0
var taken := 0
var blocked := 0
var parried := 0
var dodged := 0

var fx := Fx.new()
var projectiles := Projectiles.new()
## Son darbenin zamanı: takılmalar vuruş anına mı denk geliyor, raporda görülür.
var last_impact_msec := -100000

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	# Savaşçılar güncellendikten sonra çalışır.
	process_physics_priority = 10


func _ready() -> void:
	add_child(fx)
	projectiles.obstacles = Kit.obstacles(false)
	add_child(projectiles)
	fx.warm_up(player.global_position + Vector3(0, 1.0, 0))


func summary() -> String:
	return "Savaş: vurduğun %d (kritik %d) | öldürdüğün %d | yediğin %d | blok %d | karşı savunma %d | kaçınma %d" % [
		hits, crits, kills, taken, blocked, parried, dodged,
	]


func _physics_process(delta: float) -> void:
	_resolve_player()
	for target in targets:
		if target.alive():
			_resolve_enemy(target)
	for shot: Dictionary in projectiles.advance(delta, player, targets):
		_resolve_shot(shot)


## Oyuncunun bir savuruşu yayındaki herkese bir kez vurur.
func _resolve_player() -> void:
	var fighter: RefCounted = player.fighter
	if not fighter.hit_active():
		return
	if player.struck_swing != fighter.swing:
		player.struck_swing = fighter.swing
		player.struck.clear()
	var data: Dictionary = Rules.MOVES[fighter.move]
	for target in targets:
		if not target.alive() or player.struck.has(target):
			continue
		if not Rules.in_arc(player.global_position, player.facing(), target.global_position,
				data["range"], data["arc"], target.body_radius):
			continue
		player.struck[target] = true
		_strike(player, target, fighter.move, player.global_position)


func _resolve_enemy(attacker: CharacterBody3D) -> void:
	var fighter: RefCounted = attacker.fighter
	if not fighter.hit_active() or attacker.struck_swing == fighter.swing:
		return
	var data: Dictionary = Rules.MOVES[fighter.move]
	var from := attacker.global_position
	if data.get("projectile", false):
		attacker.struck_swing = fighter.swing
		var start := from + Vector3(sin(attacker.facing()), 0, cos(attacker.facing())) * 0.7 + Vector3(0, 1.35, 0)
		projectiles.launch(start, player.global_position + Vector3(0, 1.1, 0), data["damage"], attacker)
		return
	if not Rules.in_arc(from, attacker.facing(), player.global_position, data["range"], data["arc"], player.body_radius):
		return
	attacker.struck_swing = fighter.swing
	_strike(attacker, player, fighter.move, from)


func _resolve_shot(shot: Dictionary) -> void:
	var victim: CharacterBody3D = shot["victim"]
	var origin: Vector3 = shot["position"] - (shot["velocity"] as Vector3).normalized()
	var result := _apply(victim, shot["damage"], origin, "cast", false, true, true)
	if result == "dodged":
		# Yuvarlanırken ateş topunun içinden geçilir.
		projectiles.pass_through(shot["index"])
		return
	if result == "parried":
		var caster: CharacterBody3D = shot["owner"]
		projectiles.reflect(shot["index"], caster.global_position + Vector3(0, 1.1, 0))
	else:
		projectiles.stop(shot["index"])


func _strike(attacker: CharacterBody3D, victim: CharacterBody3D, move: String, from: Vector3) -> void:
	var data: Dictionary = Rules.MOVES[move]
	var interrupts: bool = victim == player or not victim.resists(move)
	var result := _apply(victim, data["damage"], from, move, attacker == player, interrupts, data.get("blockable", true))
	if result == "parried":
		attacker.fighter.stagger(1.3)
	if result == "hit" or result == "dead":
		# Kısa duraklama darbeye ağırlık verir.
		var heavy := move in ["heavy", "counter", "light3", "smash"]
		var pause := 0.09 if heavy else 0.05
		attacker.freeze = pause
		victim.freeze = pause
		camera.shake(0.14 if heavy else 0.06)


func _apply(victim: CharacterBody3D, base: float, from: Vector3, move: String, by_player: bool,
		interrupts: bool, blockable: bool) -> String:
	last_impact_msec = Time.get_ticks_msec()
	var roll := Rules.damage(base, _rng.randf() if by_player else 1.0, _rng.randf(), move == "counter")
	var to := victim.global_position
	var front := Rules.in_arc(to, victim.facing(), from, 99.0, 160.0, 0.4)
	var result: String = victim.fighter.receive(roll["amount"], front, interrupts, blockable)
	var above := to + Vector3(0, 1.6, 0)
	var between := from.lerp(to, 0.6) + Vector3(0, 1.2, 0)
	match result:
		"dodged":
			dodged += 1
			fx.popup(above, "KAÇINDIN", Color(0.6, 0.8, 1.0), 40)
		"parried":
			parried += 1
			fx.popup(to + Vector3(0, 0.9, 0), "KARŞI SAVUNMA", Color(1.0, 0.85, 0.3), 48)
			fx.sparks(between, Color(1.0, 0.8, 0.3))
			camera.shake(0.12)
		"blocked":
			blocked += 1
			fx.popup(above, "BLOK", Color(0.8, 0.8, 0.85), 40)
			fx.sparks(between, Color(1.0, 0.7, 0.3))
			camera.shake(0.06)
		"hit", "dead":
			if victim == player:
				taken += 1
				fx.popup(above, "-%d" % int(roll["amount"]), Color(1.0, 0.3, 0.25), 60)
				fx.sparks(to + Vector3(0, 1.2, 0), Color(0.7, 0.05, 0.03))
			else:
				hits += 1
				crits += int(roll["crit"])
				kills += int(result == "dead")
				var color := Color(1.0, 0.75, 0.2) if roll["crit"] else Color.WHITE
				fx.popup(above, "%d%s" % [int(roll["amount"]), "!" if roll["crit"] else ""], color, 84 if roll["crit"] else 60)
				fx.sparks(to + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.2))
	return result
