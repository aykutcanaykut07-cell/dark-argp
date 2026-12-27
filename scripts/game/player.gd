extends CharacterBody3D
## Oyuncu karakteri: hareket, çarpışma, yön ve animasyon.

const MODEL_PATH := "res://assets/characters/mannequin/AnimationLibrary_Godot_Standard.gltf"
const WALK_SPEED := 1.8
const JOG_SPEED := 4.0
const SPRINT_SPEED := 5.4
const ACCELERATION := 18.0
const TURN_SPEED := 12.0
## Her yürüyüş klibinin ayak kaydırmadan oynadığı yaklaşık hız (m/sn).
const CLIP_SPEEDS := {"Walk": 1.25, "Jog_Fwd": 3.8, "Sprint": 6.2}
## Yalnızca karakteri aydınlatan ışıkların katmanı.
const CHARACTER_LAYER := 2

## Ekran düzlemi: x sağ, y aşağı. Uzunluk 0..1.
var move_input := Vector2.ZERO
var sprinting := false
var camera_yaw := 0.0
var gait_name := ""

var _visual: Node3D
var _animation: AnimationPlayer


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
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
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
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("Modelde AnimationPlayer yok")
		return
	_animation = players[0]
	_play("Idle", 0.0)


## Karakter karanlık zeminde seçilsin: gölgesiz iki yön ışığı, zemini etkilemez.
func _add_character_lights() -> void:
	_character_light(Vector3(-35, 20, 0), Color(1.0, 0.82, 0.62), 0.9)
	_character_light(Vector3(-20, 190, 0), Color(0.55, 0.68, 1.0), 1.6)


func _character_light(angles: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = color
	light.light_energy = energy
	light.light_cull_mask = 1 << (CHARACTER_LAYER - 1)
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(light)


## Mankenin parlak renklerini koyu deri ve metalle değiştirir.
func _dress(model: Node) -> void:
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.25, 0.23, 0.25)
	leather.roughness = 0.45
	leather.metallic = 0.35
	leather.rim_enabled = true
	leather.rim = 0.6
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.72, 0.78)
	steel.metallic = 0.85
	steel.roughness = 0.35
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		instance.set_layer_mask_value(CHARACTER_LAYER, true)
		for surface in instance.mesh.get_surface_count():
			var original := instance.mesh.surface_get_material(surface)
			var is_joint := original != null and original.resource_name.contains("Joint")
			instance.set_surface_override_material(surface, steel if is_joint else leather)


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
	_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_animation.play(clip, blend)
	gait_name = base


func _physics_process(delta: float) -> void:
	var strength := minf(move_input.length(), 1.0)
	var direction := Vector3(move_input.x, 0.0, move_input.y).rotated(Vector3.UP, camera_yaw).normalized()
	var wanted := direction * target_speed(strength, sprinting)
	velocity = velocity.move_toward(wanted, ACCELERATION * delta)
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0

	if velocity.length() > 0.2:
		var heading := atan2(velocity.x, velocity.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, heading, 1.0 - exp(-TURN_SPEED * delta))

	if _animation == null:
		return
	var real := get_real_velocity()
	var speed := Vector2(real.x, real.z).length()
	var next := gait(speed)
	if next != gait_name:
		_play(next, 0.2)
	var reference: float = CLIP_SPEEDS.get(gait_name, 0.0)
	_animation.speed_scale = clampf(speed / reference, 0.7, 1.5) if reference > 0.0 else 1.0
