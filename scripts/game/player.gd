extends CharacterBody3D
## Oyuncu karakteri: hareket, çarpışma, yön ve animasyon.

const Rules := preload("res://scripts/combat/combat_rules.gd")
const Fighter := preload("res://scripts/combat/fighter.gd")
const Animator := preload("res://scripts/combat/combat_animator.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Weapon := preload("res://scripts/game/weapon.gd")
const Trail := preload("res://scripts/game/sword_trail.gd")
const Kit := preload("res://scripts/world/dungeon_kit.gd")
## Mermi ve alan saldırıları bu uzaklığa kadar kendiliğinden nişan alır.
const SHOT_RANGE := 14.0
## Joystick itiliyken yalnız bu açı içindeki (yarım) rakibe nişan alınır.
const SHOT_CONE := 50.0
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
## Son uzak saldırının hedefi ve farenin gösterdiği nokta.
var aim_target: CharacterBody3D
var aim_point := Vector3.INF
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
var _blockers: Array[Vector3] = Kit.obstacles(false)
var _trail: MeshInstance3D
var _seen_serial := 0
var _dodge_direction := Vector3.ZERO
var _aim := Vector3.INF
var _was_dead := false
var _spin_base := 0.0
var _barrier: MeshInstance3D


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
	var kit: Dictionary = Classes.DATA[class_id]
	fighter.max_health = kit["health"]
	fighter.health = kit["health"]
	fighter.light_move = kit["light"]
	fighter.heavy_move = kit["heavy"]
	fighter.counter_move = kit["counter"]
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
	_tint(model, kit["cloth"])
	match kit["weapon"]:
		"sword":
			var sword := Weapon.attach_sword(model)
			if sword:
				_dress(sword)
				_trail = Trail.new()
				_trail.sword = sword
				add_child(_trail)
		"knife":
			var knife := Weapon.attach(model, Weapon.KNIFE, 1.3)
			if knife:
				_dress(knife)
		"orb":
			_attach_orb(model)
			_build_barrier()
			_animator.block_clip = "Spell_Simple_Idle"
			_animator.block_speed = 1.0
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("Modelde AnimationPlayer yok")
		return
	_animation = players[0]
	_play("Idle", 0.0)


## Sınıflar kıyafet renginden tanınır.
func _tint(model: Node, color: Color) -> void:
	if color == Color(1, 1, 1):
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface)
			if source.resource_name.contains("Ranger"):
				var material := source.duplicate() as StandardMaterial3D
				material.albedo_color = color
				mesh.set_surface_override_material(surface, material)


## Büyücünün silahı: sol elde duran ışık küresi.
func _attach_orb(model: Node) -> void:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or (skeletons[0] as Skeleton3D).find_bone("hand_l") < 0:
		push_error("Sol el kemiği bulunamadı")
		return
	var holder := BoneAttachment3D.new()
	(skeletons[0] as Skeleton3D).add_child(holder)
	holder.bone_name = "hand_l"
	var core := SphereMesh.new()
	core.radius = 0.055
	core.height = 0.11
	core.radial_segments = 10
	core.rings = 6
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(0.85, 0.8, 1.0)
	core.material = hot
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(0.45, 0.3, 1.0, 0.7)
	glow.albedo_texture = Kit._soft_dot(64)
	var halo := QuadMesh.new()
	halo.size = Vector2(0.42, 0.42)
	halo.material = glow
	for mesh: Mesh in [core, halo]:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = Vector3(0, 0.13, 0.03)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(instance)


## Büyücünün bloğu: önünde yarı saydam büyü kalkanı.
func _build_barrier() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rim = smoothstep(0.62, 0.95, r) * smoothstep(1.0, 0.95, r);
	float fill = smoothstep(1.0, 0.0, r) * 0.12;
	float rings = (0.5 + 0.5 * sin(r * 22.0 - TIME * 7.0)) * 0.10 * step(r, 0.95);
	ALBEDO = vec3(0.4, 0.5, 1.0);
	ALPHA = clamp(rim * 0.8 + fill + rings, 0.0, 1.0);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2(1.5, 1.8)
	quad.material = material
	_barrier = MeshInstance3D.new()
	_barrier.mesh = quad
	_barrier.position = Vector3(0, 1.05, 0.75)
	_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barrier.visible = false
	_visual.add_child(_barrier)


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
	if fighter.state == &"attack" and is_ranged(fighter.move):
		_aim_ranged()
		return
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


static func is_ranged(move: String) -> bool:
	var data: Dictionary = Rules.MOVES[move]
	return data.has("shot") or data.has("area") or data.has("chain")


## Arada sütun veya sandık yoksa atış hedefe ulaşır.
func clear_shot(to: Vector3) -> bool:
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(to.x, to.z)
	for circle in _blockers:
		var center := Vector2(circle.x, circle.y)
		if Geometry2D.get_closest_point_to_segment(center, a, b).distance_to(center) < circle.z:
			return false
	return true


## Mermi nişanı: fare noktası, yoksa joystick yönündeki (yoksa en yakın) görünen rakip.
func _aim_ranged() -> void:
	var direction := _input_direction()
	aim_target = null
	aim_point = _aim
	var best := SHOT_RANGE
	for candidate in targets:
		if not candidate.alive():
			continue
		var to := candidate.global_position - global_position
		var distance := to.length()
		var wanted := _aim - global_position if _aim != Vector3.INF else direction
		var off := rad_to_deg(Vector2(wanted.x, wanted.z).angle_to(Vector2(to.x, to.z)))
		if wanted != Vector3.ZERO and absf(off) > SHOT_CONE:
			continue
		if distance < best and clear_shot(candidate.global_position):
			best = distance
			aim_target = candidate
	if aim_target:
		_face(aim_target.global_position - global_position)
	elif _aim != Vector3.INF:
		_face(_aim - global_position)
	else:
		_face(direction)
	_aim = Vector3.INF
	_spin_base = facing()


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
	if _barrier:
		_barrier.visible = fighter.state == &"block"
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
