extends CharacterBody3D
## Antrenman hedefi: yerinde durur, yaklaşana belli aralıklarla vurur, darbeye tepki verir.
## Gerçek düşman yapay zekâsı Aşama 5'tedir.

const Fighter := preload("res://scripts/combat/fighter.gd")
const Animator := preload("res://scripts/combat/combat_animator.gd")
const Weapon := preload("res://scripts/game/weapon.gd")
const StatusFx := preload("res://scripts/game/status_fx.gd")
const Trail := preload("res://scripts/game/sword_trail.gd")
const MODEL := preload("res://assets/characters/mannequin/AnimationLibrary_Godot_Standard.gltf")
const ATTACK_PAUSE := 2.6
const NOTICE_RANGE := 7.0
const ATTACK_RANGE := 2.7
const CHARACTER_LAYER := 2

const body_radius := 0.45

var fighter := Fighter.new(240.0)
var target: Node3D
var struck_swing := -1
var active := true
var freeze := 0.0
## Testlerde vuruşları kapatmak için.
var passive := false

var _visual: Node3D
var _animation: AnimationPlayer
var _animator := Animator.new()
var _status := StatusFx.new()
var _trail: MeshInstance3D
var _warning: Label3D
var _cooldown := 1.2
var _collider: CollisionShape3D


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	add_child(collider)
	_collider = collider
	collision_layer = 4
	collision_mask = 1

	_visual = Node3D.new()
	add_child(_visual)
	var model: Node = MODEL.instantiate()
	_visual.add_child(model)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color(0.33, 0.2, 0.1)
	straw.roughness = 0.9
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = straw
		(node as MeshInstance3D).set_layer_mask_value(CHARACTER_LAYER, true)
	var sword := Weapon.attach_sword(model)
	_trail = Trail.new()
	_trail.sword = sword
	add_child(_trail)
	_animation = model.find_children("*", "AnimationPlayer", true, false)[0]
	add_child(_status)
	_status.setup(model)
	_idle()

	_warning = _label(2.45, 110, Color(1.0, 0.25, 0.15))
	_warning.text = "!"


func _label(height: float, size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = size
	label.pixel_size = 0.005
	label.outline_size = 12
	label.modulate = color
	add_child(label)
	return label


func facing() -> float:
	return _visual.rotation.y


func alive() -> bool:
	return fighter.state != &"dead"


## Kendi saldırısını hafif vuruşla yarıda kesmez: karşılıklı okuma gerekir.
func resists(move: String) -> bool:
	return fighter.state == &"attack" and not move in ["heavy", "counter", "light3", "ember", "frost", "bolt"]


func element_factor(_element: String) -> float:
	return 1.0


## Godot içe aktarırken "_Loop" ekini atabilir.
func _idle_clip() -> String:
	return "Idle_Loop" if _animation.has_animation("Idle_Loop") else "Idle"


func _idle() -> void:
	var clip := _idle_clip()
	var resource := _animation.get_animation(clip)
	if resource.loop_mode != Animation.LOOP_LINEAR:
		resource.loop_mode = Animation.LOOP_LINEAR
	_animation.speed_scale = 1.0
	_animation.play(clip, 0.2)


func _physics_process(delta: float) -> void:
	if freeze > 0.0:
		freeze -= delta
	else:
		fighter.update(delta)
	var near := INF
	if target:
		var to := target.global_position - global_position
		near = Vector2(to.x, to.z).length()
		# Vuruş başladıktan sonra dönmez: yana kaçınma işe yarar.
		var may_turn: bool = fighter.state == &"free" or (fighter.winding_up() and fighter.time < 0.35)
		if near < NOTICE_RANGE and may_turn:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to.x, to.z), 1.0 - exp(-8.0 * delta))
	# Yıkılan hedef yolu kapatmaz; yenilen oyuncuya vurulmaz.
	_collider.disabled = fighter.state == &"dead"
	var target_alive: bool = target != null and target.fighter.state != &"dead"
	if fighter.state == &"free" and near < ATTACK_RANGE and target_alive and not passive:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_cooldown = ATTACK_PAUSE
			fighter.start_move("dummy")
	if not _animator.apply(fighter, _animation, freeze > 0.0):
		if _animation.current_animation != _idle_clip():
			_idle()
	_trail.emitting = fighter.hit_active()
	_status.show_statuses(fighter)
	if fighter.state == &"attack":
		_animation.speed_scale *= fighter.speed_factor()
	_warning.visible = fighter.winding_up()
