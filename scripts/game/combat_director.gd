extends Node3D
## Savuruşların kime değdiğini hesaplar; hasar yazısı, kıvılcım ve sayaçlar.

const Fx := preload("res://scripts/game/combat_fx.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")

var player: CharacterBody3D
var dummy: CharacterBody3D
var camera: Camera3D

## Raporda gösterilen sayaçlar.
var hits := 0
var crits := 0
var taken := 0
var blocked := 0
var parried := 0
var dodged := 0

var _rng := RandomNumberGenerator.new()
var fx := Fx.new()
## Son darbenin zamanı: takılmalar vuruş anına mı denk geliyor, raporda görülür.
var last_impact_msec := -100000


func _init() -> void:
	# Savaşçılar güncellendikten sonra çalışır.
	process_physics_priority = 10


func _ready() -> void:
	add_child(fx)
	fx.warm_up(player.global_position + Vector3(0, 1.0, 0))


func summary() -> String:
	return "Savaş: vurduğun %d (kritik %d) | yediğin %d | blok %d | karşı savunma %d | kaçınma %d" % [
		hits, crits, taken, blocked, parried, dodged,
	]


func _physics_process(_delta: float) -> void:
	_resolve(player, dummy)
	_resolve(dummy, player)


func _resolve(attacker: CharacterBody3D, victim: CharacterBody3D) -> void:
	var fighter: RefCounted = attacker.fighter
	if not fighter.hit_active() or attacker.struck_swing == fighter.swing:
		return
	var data: Dictionary = Rules.MOVES[fighter.move]
	var from := attacker.global_position
	var to := victim.global_position
	if not Rules.in_arc(from, attacker.facing(), to, data["range"], data["arc"], victim.body_radius):
		return
	attacker.struck_swing = fighter.swing
	last_impact_msec = Time.get_ticks_msec()
	var roll := Rules.damage(data["damage"], _rng.randf() if attacker == player else 1.0,
		_rng.randf(), fighter.move == "counter")
	var front := Rules.in_arc(to, victim.facing(), from, 99.0, 160.0, attacker.body_radius)
	# Hedef kendi saldırısını hafif vuruşla yarıda kesmez: karşılıklı okuma gerekir.
	var interrupts: bool = victim == player or victim.fighter.state != &"attack" or fighter.move in ["heavy", "counter", "light3"]
	var result: String = victim.fighter.receive(roll["amount"], front, interrupts)
	var above := to + Vector3(0, 1.6, 0)
	var heavy: bool = fighter.move in ["heavy", "counter", "light3"]
	match result:
		"dodged":
			dodged += 1
			fx.popup(above, "KAÇINDIN", Color(0.6, 0.8, 1.0), 40)
		"parried":
			parried += 1
			fighter.stagger(1.3)
			fx.popup(to + Vector3(0, 0.9, 0), "KARŞI SAVUNMA", Color(1.0, 0.85, 0.3), 48)
			fx.sparks(from.lerp(to, 0.5) + Vector3(0, 1.3, 0), Color(1.0, 0.8, 0.3))
			camera.shake(0.12)
		"blocked":
			blocked += 1
			fx.popup(above, "BLOK", Color(0.8, 0.8, 0.85), 40)
			fx.sparks(from.lerp(to, 0.6) + Vector3(0, 1.2, 0), Color(1.0, 0.7, 0.3))
			camera.shake(0.06)
		"hit", "dead":
			if attacker == player:
				hits += 1
				crits += int(roll["crit"])
				var color := Color(1.0, 0.75, 0.2) if roll["crit"] else Color.WHITE
				fx.popup(above, "%d%s" % [int(roll["amount"]), "!" if roll["crit"] else ""], color, 84 if roll["crit"] else 60)
				fx.sparks(to + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.2))
			else:
				taken += 1
				fx.popup(above, "-%d" % int(roll["amount"]), Color(1.0, 0.3, 0.25), 60)
				fx.sparks(to + Vector3(0, 1.2, 0), Color(0.7, 0.05, 0.03))
			# Kısa duraklama darbeye ağırlık verir.
			var pause := 0.09 if heavy else 0.05
			attacker.freeze = pause
			victim.freeze = pause
			camera.shake(0.14 if heavy else 0.06)
