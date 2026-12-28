extends CharacterBody3D
## Oyuncu karakteri: hareket, çarpışma, yön ve animasyon.

const Rules := preload("res://scripts/combat/combat_rules.gd")
const Fighter := preload("res://scripts/combat/fighter.gd")
const Animator := preload("res://scripts/combat/combat_animator.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Weapon := preload("res://scripts/game/weapon.gd")
const Trail := preload("res://scripts/game/sword_trail.gd")
## Bu uzaklıktaki hedefe saldırı ve blok yönü kendiliğinden döner.
const AIM_RANGE := 3.6
const MODEL_PATH := "res://assets/characters/ranger/ranger.gltf"
const WALK_SPEED := 1.8
const JOG_SPEED := 4.0
const SPRINT_SPEED := 5.4
const ACCELERATION := 18.0
const TURN_SPEED := 12.0
## Her yürüyüş klibinin ayak kaydırmadan oynadığı yaklaşık hız (m/sn).
const CLIP_SPEEDS := {"Walk": 1.25, "Jog_Fwd": 3.8, "Sprint": 6.2}
## Yalnızca karakteri aydınlatan ışıkların katmanı.
const CHARACTER_LAYER := 2
## Çarpışma katmanları: 1 oda, 2 oyuncu, 3 düşman.
const BODY_LAYER := 2
const BODY_MASK := 1 | 4

## Ekran düzlemi: x sağ, y aşağı. Uzunluk 0..1.
var move_input := Vector2.ZERO
var class_id := "warrior"
## Saldır basılıyken hareket komboyu kesmez.
var attack_held := false
var sprinting := false
var camera_yaw := 0.0
var gait_name := ""

var fighter := Fighter.new(100.0)
var targets: Array[CharacterBody3D] = []
var spawn := Vector3.ZERO
var struck_swing := -1
## Bu savuruşta vurulanlar.
var struck := {}
var freeze := 0.0
const body_radius := 0.35

var _visual: Node3D
var _animation: AnimationPlayer
var _animator := Animator.new()
var _trail: MeshInstance3D
var _seen_serial := 0
var _dodge_direction := Vector3.ZERO
var _aim := Vector3.INF
var _was_dead := false
var _spin_base := 0.0


static func target_speed(strength: float, sprint: bool) -> float:
	if strength < 0.1:
		return 0.0
	if sprint:
		return SPRINT_SPEED
	return WALK_SPEED if strength < 0.55 else JOG_SPEED


static func gait(speed: float) -> String:
	if speed < 0.2:
		return "Idle"
	if speed < 2.6:
		return "Walk"
	if speed < 5.0:
		return "Jog_Fwd"
	return "Sprint"


func _ready() -> void:
	fighter.hurt_time = Rules.PLAYER_HURT_TIME
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CapsuleShape3D.new()
	collision_layer = BODY_LAYER
	collision_mask = BODY_MASK
	shape.radius = body_radius
	shape.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	add_child(collider)

	_visual = Node3D.new()
	add_child(_visual)
	var model: Node = (load(MODEL_PATH) as PackedScene).instantiate()
	_visual.add_child(model)
	_dress(model)
	_add_character_lights()
	var sword := Weapon.attach_sword(model)
	if sword:
		_dress(sword)
		_trail = Trail.new()
		_trail.sword = sword
		add_child(_trail)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("Modelde AnimationPlayer yok")
		return
	_animation = players[0]
	_play("Idle", 0.0)


## Karakter karanlık zeminde seçilsin: gölgesiz iki yön ışığı, zemini etkilemez.
func _add_character_lights() -> void:
	_character_light(Vector3(-35, 20, 0), Color(1.0, 0.84, 0.66), 1.3)
	_character_light(Vector3(-20, 190, 0), Color(0.55, 0.68, 1.0), 1.1)


func _character_light(angles: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = color
	light.light_energy = energy
	light.light_cull_mask = 1 << (CHARACTER_LAYER - 1)
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(light)


## Kendi dokuları korunur; karakter ışıklarının katmanına alınır.
func _dress(model: Node) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_layer_mask_value(CHARACTER_LAYER, true)


func clip_for(base: String) -> String:
	for candidate: String in [base + "_Loop", base]:
		if _animation.has_animation(candidate):
			return candidate
	return ""


func current_clip() -> String:
	return _animation.current_animation if _animation else ""


func _play(base: String, blend: float) -> void:
	var clip := clip_for(base)
	if clip.is_empty():
		push_error("Animasyon bulunamadı: " + base)
		return
	var resource := _animation.get_animation(clip)
	if resource.loop_mode != Animation.LOOP_LINEAR:
		resource.loop_mode = Animation.LOOP_LINEAR
	_animation.play(clip, blend)
	gait_name = base


func facing() -> float:
	return _visual.rotation.y


## kind: "light" veya "heavy". aim: PC'de farenin gösterdiği zemin noktası.
func attack(kind: String, aim: Vector3 = Vector3.INF) -> void:
	_aim = aim
	fighter.request_attack(kind)


func skills() -> Array:
	return Classes.DATA[class_id]["skills"]


func skill(index: int) -> void:
	fighter.request_skill(skills()[index])


func dodge() -> void:
	fighter.request_dodge()


func _input_direction() -> Vector3:
	if move_input.length() < 0.1:
		return Vector3.ZERO
	return Vector3(move_input.x, 0.0, move_input.y).rotated(Vector3.UP, camera_yaw).normalized()


func _nearest_target(reach: float = AIM_RANGE) -> CharacterBody3D:
	var best: CharacterBody3D = null
	var best_distance := reach
	for candidate in targets:
		var distance := global_position.distance_to(candidate.global_position)
		if candidate.alive() and distance < best_distance:
			best = candidate
			best_distance = distance
	return best


func _face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		_visual.rotation.y = atan2(direction.x, direction.z)


## Yeni bir eylem başladı: yönünü belirle.
func _on_action() -> void:
	var target := _nearest_target()
	if fighter.state == &"attack" and Skills.DATA.has(fighter.move):
		_aim_skill()
		return
	# Blok, yakında rakip yoksa uzaktaki büyücüye döner.
	if fighter.state == &"block" and target == null:
		target = _nearest_target(12.0)
	match fighter.state:
		&"attack", &"block":
			if _aim != Vector3.INF:
				_face(_aim - global_position)
			elif target:
				_face(target.global_position - global_position)
			else:
				_face(_input_direction())
			_aim = Vector3.INF
		&"dodge":
			_dodge_direction = _input_direction()
			if _dodge_direction == Vector3.ZERO:
				# Yön verilmediyse rakipten uzağa yuvarlanır.
				if target:
					_dodge_direction = (global_position - target.global_position).normalized()
				else:
					_dodge_direction = Vector3(sin(facing()), 0.0, cos(facing()))
			_face(_dodge_direction)


## Atılma joystick yönüne gider (kaçmak için de kullanılır), diğerleri en yakın rakibe döner.
func _aim_skill() -> void:
	var direction := _input_direction()
	var target := _nearest_target(7.0)
	if target and (fighter.move != "bolt" or direction == Vector3.ZERO):
		direction = target.global_position - global_position
	_face(direction)
	_spin_base = facing()


## Kor Girdabı sırasında gövde bir tur döner.
func _spin() -> void:
	if fighter.state != &"attack" or fighter.move != "ember":
		return
	var data: Dictionary = Rules.MOVES[fighter.move]
	var turn := clampf((fighter.time - float(data["hit_start"])) / (float(data["hit_end"]) - float(data["hit_start"])), 0.0, 1.0)
	_visual.rotation.y = _spin_base + TAU * turn


func _physics_process(delta: float) -> void:
	if freeze > 0.0:
		freeze -= delta
	else:
		if fighter.state == &"attack" and move_input.length() > 0.5 and not attack_held:
			fighter.cancel_for_movement()
		fighter.update(delta)
	if _was_dead and fighter.state != &"dead":
		position = spawn
	_was_dead = fighter.state == &"dead"
	if fighter.serial != _seen_serial:
		_seen_serial = fighter.serial
		_on_action()

	_spin()
	_move_body(delta)
	if _trail:
		_trail.emitting = fighter.hit_active()
	if _animation == null:
		return
	if _animator.apply(fighter, _animation, freeze > 0.0):
		gait_name = ""
		return
	var real := get_real_velocity()
	var speed := Vector2(real.x, real.z).length()
	var next := gait(speed)
	if next != gait_name:
		_play(next, 0.2)
	var reference: float = CLIP_SPEEDS.get(gait_name, 0.0)
	_animation.speed_scale = clampf(speed / reference, 0.7, 1.5) if reference > 0.0 else 1.0


func _move_body(delta: float) -> void:
	match fighter.state:
		&"free":
			var strength := minf(move_input.length(), 1.0)
			var wanted := _input_direction() * target_speed(strength, sprinting)
			velocity = velocity.move_toward(wanted, ACCELERATION * delta)
		&"attack":
			var data: Dictionary = Rules.MOVES[fighter.move]
			var target := _nearest_target()
			var close := target != null and global_position.distance_to(target.global_position) < 1.3
			if data.has("dash"):
				var dashing: bool = fighter.time >= data["hit_start"] and fighter.time <= data["hit_end"]
				velocity = Vector3(sin(facing()), 0.0, cos(facing())) * float(data["dash"]) if dashing else Vector3.ZERO
			elif fighter.time < data["hit_start"] and not close:
				velocity = Vector3(sin(facing()), 0.0, cos(facing())) * float(data["lunge"])
			else:
				velocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)
		&"dodge":
			var fade := clampf((Rules.DODGE_TIME - fighter.time) / 0.2, 0.15, 1.0)
			velocity = _dodge_direction * Rules.DODGE_SPEED * fade
		_:
			velocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)
	if freeze > 0.0:
		return
	velocity.y = 0.0
	# Yuvarlanırken ve atılırken düşmanların arasından geçilir.
	var passing: bool = fighter.state == &"dodge" or (fighter.state == &"attack" and Rules.MOVES[fighter.move].has("dash"))
	collision_mask = 1 if passing else BODY_MASK
	move_and_slide()
	position.y = 0.0

	if fighter.state == &"free" and velocity.length() > 0.2:
		var heading := atan2(velocity.x, velocity.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, heading, 1.0 - exp(-TURN_SPEED * delta))
