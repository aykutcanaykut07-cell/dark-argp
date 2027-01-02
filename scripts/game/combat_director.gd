extends Node3D
## Savuruşların ve ateş toplarının kime değdiğini hesaplar; yazı, kıvılcım ve sayaçlar.

const Fx := preload("res://scripts/game/combat_fx.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Projectiles := preload("res://scripts/game/projectiles.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const SkillFx := preload("res://scripts/game/skill_fx.gd")
const PlayerShots := preload("res://scripts/game/player_shots.gd")
const Types := preload("res://scripts/enemy/enemy_types.gd")
## Hasar yazısının türe göre rengi.
const ELEMENT_COLORS := {"fire": Color(1.0, 0.55, 0.15), "ice": Color(0.55, 0.85, 1.0), "lightning": Color(0.8, 0.7, 1.0)}

## Bir düşman öldüğünde (yanarak ölenler dahil).
signal killed(victim: CharacterBody3D)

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
var skills_used := 0

var fx := Fx.new()
var projectiles := Projectiles.new()
var skill_fx := SkillFx.new()
var shots := PlayerShots.new()
## Son darbenin zamanı: takılmalar vuruş anına mı denk geliyor, raporda görülür.
var last_impact_msec := -100000

var _rng := RandomNumberGenerator.new()
var _cast_swing := -1
var _last_position := Vector3.ZERO
## Gecikmeli patlamalar: {"left", "at", "move", "radius"}.
var _blasts: Array[Dictionary] = []


func _init() -> void:
	# Savaşçılar güncellendikten sonra çalışır.
	process_physics_priority = 10


func _ready() -> void:
	add_child(fx)
	projectiles.obstacles = Kit.obstacles(false)
	add_child(projectiles)
	fx.warm_up(player.global_position + Vector3(0, 1.0, 0))
	add_child(skill_fx)
	skill_fx.warm_up(player.global_position)
	shots.obstacles = Kit.obstacles(false)
	add_child(shots)
	shots.warm_up(player.global_position)


func summary() -> String:
	return "Savaş: vurduğun %d (kritik %d) | öldürdüğün %d | yediğin %d | blok %d | karşı savunma %d | kaçınma %d | yetenek %d" % [
		hits, crits, kills, taken, blocked, parried, dodged, skills_used,
	]


func _physics_process(delta: float) -> void:
	if player.fighter.state == &"dead":
		_blasts.clear()
		shots.clear()
	_cast_effects()
	_advance_blasts(delta)
	for hit: Dictionary in shots.advance(delta, targets):
		_land_shot(hit)
	_show_burns()
	_resolve_player()
	for target in targets:
		if target.alive():
			_resolve_enemy(target)
	for shot: Dictionary in projectiles.advance(delta, player, targets):
		_resolve_shot(shot)


## Vuruş anında bir kez: yetenek görüntüsü, mermi, patlama veya zincir.
func _cast_effects() -> void:
	var fighter: RefCounted = player.fighter
	var at: Vector3 = player.global_position
	if fighter.state == &"attack":
		var data: Dictionary = Rules.MOVES[fighter.move]
		if fighter.time >= data["hit_start"]:
			if fighter.swing != _cast_swing:
				_cast_swing = fighter.swing
				_last_position = at
				skills_used += int(Skills.DATA.has(fighter.move))
				_release(fighter.move, data)
			if fighter.move == "bolt" and fighter.time <= data["hit_end"]:
				skill_fx.bolt(_last_position, at)
	_last_position = at


func _release(move: String, data: Dictionary) -> void:
	var at: Vector3 = player.global_position
	var yaw: float = player.facing()
	match move:
		"ember":
			skill_fx.ember(at)
			camera.shake(0.1)
		"frost":
			skill_fx.frost(at, yaw)
			camera.shake(0.12)
		"nova":
			skill_fx.nova(at)
			camera.shake(0.12)
	var target: CharacterBody3D = player.aim_target
	if target and not target.alive():
		target = null
	if data.has("shot"):
		_throw(move, data["shot"], target)
	elif data.has("area"):
		var area: Dictionary = data["area"]
		var center := at + Vector3(sin(yaw), 0, cos(yaw)) * float(area["ahead"])
		if target:
			center = target.global_position
		elif player.aim_point != Vector3.INF:
			center = at + (player.aim_point - at).limit_length(area["reach"])
		center.y = 0.0
		skill_fx.meteor(center, area["delay"])
		_blasts.append({"left": area["delay"], "at": center, "move": move, "radius": area["radius"]})
	elif data.has("chain"):
		_chain_lightning(move, data["chain"], target)


func _throw(move: String, shot: Dictionary, target: CharacterBody3D) -> void:
	var yaw: float = player.facing()
	# Hedef hâlâ öndeyse atış anındaki konumuna gider.
	if target:
		var to := target.global_position - player.global_position
		var toward := atan2(to.x, to.z)
		if absf(angle_difference(yaw, toward)) < deg_to_rad(30.0):
			yaw = toward
	var count: int = shot.get("count", 1)
	var spread := deg_to_rad(float(shot.get("spread", 0.0)))
	# Yelpazede aynı düşman tek bıçaktan hasar alır.
	var struck := {}
	for i in count:
		var angle: float = yaw if count == 1 else yaw - spread / 2.0 + spread * i / (count - 1)
		var direction := Vector3(sin(angle), 0, cos(angle))
		shots.launch(player.global_position + direction * 0.5 + Vector3(0, 1.2, 0), direction, move, struck)


func _land_shot(hit: Dictionary) -> void:
	var move: String = hit["move"]
	var at: Vector3 = hit["at"]
	var splash: float = Rules.MOVES[move]["shot"].get("splash", 0.0)
	if splash <= 0.0:
		_strike(player, hit["victim"], move, hit["from"], false)
		return
	at.y = 0.0
	skill_fx.explode(at, splash, ELEMENT_COLORS.get(Rules.MOVES[move].get("element", ""), Color(0.6, 0.4, 1.0)))
	camera.shake(0.12)
	_blast(move, at, splash)


func _blast(move: String, center: Vector3, radius: float) -> void:
	for target in targets:
		if not target.alive():
			continue
		var flat := Vector2(target.global_position.x - center.x, target.global_position.z - center.z)
		if flat.length() <= radius + target.body_radius:
			_strike(player, target, move, center, false)


func _advance_blasts(delta: float) -> void:
	for blast in _blasts.duplicate():
		blast["left"] -= delta
		if blast["left"] > 0.0:
			continue
		_blasts.erase(blast)
		skill_fx.explode(blast["at"], blast["radius"], ELEMENT_COLORS["fire"])
		camera.shake(0.18)
		_blast(blast["move"], blast["at"], blast["radius"])


## İlk hedeften başlayıp her seferinde henüz vurulmamış en yakın düşmana sıçrar.
func _chain_lightning(move: String, chain: Dictionary, first: CharacterBody3D) -> void:
	var at: Vector3 = player.global_position
	var yaw: float = player.facing()
	var path: Array[Vector3] = [at]
	var left: Array = targets.filter(func(target: CharacterBody3D) -> bool: return target.alive())
	var next: CharacterBody3D = first
	while next and path.size() <= int(chain["targets"]):
		var from := path[-1]
		left.erase(next)
		path.append(next.global_position)
		_strike(player, next, move, from, false)
		var best: float = chain["jump"]
		next = null
		for candidate: CharacterBody3D in left:
			var distance := candidate.global_position.distance_to(path[-1])
			if distance <= best:
				best = distance
				next = candidate
	if path.size() == 1:
		path.append(at + Vector3(sin(yaw), 0, cos(yaw)) * 5.0)
	skill_fx.arc(path)
	camera.shake(0.12)


## Yanma hasarı yazıyla gösterilir; yanarak ölen de sayılır.
func _show_burns() -> void:
	for target in targets:
		var burned: float = target.fighter.burn_damage
		if burned <= 0.0:
			continue
		target.fighter.burn_damage = 0.0
		fx.popup(target.global_position + Vector3(0, 1.5, 0), "%d" % int(burned), ELEMENT_COLORS["fire"], 40)
		if target.fighter.state == &"dead":
			kills += 1
			killed.emit(target)


## Oyuncunun bir savuruşu yayındaki herkese bir kez vurur.
func _resolve_player() -> void:
	var fighter: RefCounted = player.fighter
	if not fighter.hit_active():
		return
	if player.struck_swing != fighter.swing:
		player.struck_swing = fighter.swing
		player.struck.clear()
	var data: Dictionary = Rules.MOVES[fighter.move]
	# Mermi ve alan saldırıları kendi yolundan vurur.
	if player.is_ranged(fighter.move):
		return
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


## melee false: uzaktan vuruşta saldıran duraklamaz.
func _strike(attacker: CharacterBody3D, victim: CharacterBody3D, move: String, from: Vector3, melee: bool = true) -> void:
	var data: Dictionary = Rules.MOVES[move]
	var interrupts: bool = victim == player or not victim.resists(move)
	var result := _apply(victim, data["damage"], from, move, attacker == player, interrupts, data.get("blockable", true))
	if result == "parried":
		attacker.fighter.stagger(1.3)
	if result == "hit" or result == "dead":
		# Kısa duraklama darbeye ağırlık verir.
		var heavy := move == "smash" or move in Types.HEAVY_MOVES
		var pause := 0.09 if heavy else 0.05
		if melee:
			attacker.freeze = pause
		victim.freeze = pause
		camera.shake(0.14 if heavy else (0.06 if melee else 0.03))


func _apply(victim: CharacterBody3D, base: float, from: Vector3, move: String, by_player: bool,
		interrupts: bool, blockable: bool) -> String:
	last_impact_msec = Time.get_ticks_msec()
	var element: String = Rules.MOVES[move].get("element", "")
	if element != "":
		base *= victim.element_factor(element)
	var chance := Rules.CRIT_CHANCE
	var multiplier := Rules.CRIT_MULTIPLIER
	if by_player:
		base *= player.damage_factor(move)
		chance += player.stats["crit"]
		multiplier += player.stats["crit_mult"]
	var roll := Rules.damage(base, _rng.randf() if by_player else 1.0, _rng.randf(), Rules.MOVES[move].get("crit", false),
		chance, multiplier)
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
				if element != "":
					color = ELEMENT_COLORS[element]
				fx.popup(above, "%d%s" % [int(roll["amount"]), "!" if roll["crit"] else ""], color, 84 if roll["crit"] else 60)
				fx.sparks(to + Vector3(0, 1.2, 0), ELEMENT_COLORS.get(element, Color(1.0, 0.55, 0.2)))
				if result == "hit" and victim.has_method("provoke"):
					victim.provoke()
				if result == "hit":
					victim.fighter.apply_status(Rules.MOVES[move].get("status", ""))
				else:
					killed.emit(victim)
	return result
