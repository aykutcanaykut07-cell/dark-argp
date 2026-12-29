extends CharacterBody3D
## Bir Küllenmiş: gövde, görünüş, hareket ve animasyon. Kararları brain.gd verir.

const Types := preload("res://scripts/enemy/enemy_types.gd")
const Brain := preload("res://scripts/enemy/brain.gd")
const NavGrid := preload("res://scripts/enemy/nav_grid.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Fighter := preload("res://scripts/combat/fighter.gd")
const Animator := preload("res://scripts/combat/combat_animator.gd")
const Weapon := preload("res://scripts/game/weapon.gd")
const MODEL := preload("res://assets/characters/ashen/ashen.gltf")
const StatusFx := preload("res://scripts/game/status_fx.gd")
const CHARACTER_LAYER := 2
## Çarpışma katmanları: 1 oda, 2 oyuncu, 3 düşman.
const LAYER := 4
const MASK := 1 | 2 | 4
const SINK_AFTER := 2.6
const REMOVE_AFTER := 4.2
const PATH_EVERY := 0.25

var kind := "husk"
var data: Dictionary
var fighter: RefCounted
var brain: RefCounted
var nav: NavGrid
var target: CharacterBody3D
## Aynı anda saldıranları sınırlayan kurucu (encounter).
var squad: Node
var active := false
var struck_swing := -1
var freeze := 0.0
var body_radius := 0.4
## Testlerde düşmanı dondurmak için.
var passive := false

var _visual: Node3D
var _animation: AnimationPlayer
var _animator := Animator.new()
var _collider: CollisionShape3D
var _warning: Label3D
var _status := StatusFx.new()
var _home := Vector3.ZERO
var _patrol := Vector3.ZERO
var _patrol_wait := 1.0
var _waypoint := Vector3.ZERO
var _path_left := 0.0
var _last_seen := Vector3.ZERO
var _dead_for := 0.0
var _rng := RandomNumberGenerator.new()

## Tür ve malzeme başına tek kopya: bellek ve gölgelendirici derlemesi artmaz.
static var _materials := {}


func setup(type_name: String, seed_value: int) -> void:
	kind = type_name
	data = Types.DATA[kind]
	fighter = Fighter.new(data["health"])
	fighter.respawns = false
	brain = Brain.new(data, seed_value)
	_rng.seed = seed_value
	body_radius = 0.4 * float(data["scale"])


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = LAYER
	collision_mask = MASK
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = 1.8
	_collider = CollisionShape3D.new()
	_collider.shape = shape
	_collider.position.y = 0.9
	add_child(_collider)

	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * float(data["scale"])
	add_child(_visual)
	var model: Node = MODEL.instantiate()
	_visual.add_child(model)
	_dress(model)
	if data["weapon"] != "":
		var axe := Weapon.attach(model, Weapon.AXE, 1.55 if data["weapon"] == "great_axe" else 1.0)
		if axe:
			_mark_layer(axe)
	_animation = model.find_children("*", "AnimationPlayer", true, false)[0]
	add_child(_status)
	_status.setup(model)
	_status.scale = Vector3.ONE * float(data["scale"])

	_warning = Label3D.new()
	_warning.position.y = 1.9 * float(data["scale"]) + 0.25
	_warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_warning.no_depth_test = true
	_warning.font_size = 110
	_warning.pixel_size = 0.005
	_warning.outline_size = 12
	_warning.visible = false
	add_child(_warning)
	deactivate()


## Bu türün kıyafeti kalır, diğerleri silinir; renkler verilir.
func _dress(model: Node) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.name != "head" and mesh.name != data["mesh"]:
			mesh.free()
			continue
		mesh.set_layer_mask_value(CHARACTER_LAYER, true)
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface)
			var key := "%s/%s" % [kind, source.resource_name]
			if not _materials.has(key):
				_materials[key] = _tinted(source)
			mesh.set_surface_override_material(surface, _materials[key])


func _tinted(source: Material) -> Material:
	var material := source.duplicate() as StandardMaterial3D
	var id := source.resource_name
	if id.contains("Eye"):
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_texture = null
		material.albedo_color = data["eyes"]
	elif id.contains("Superhero") or id.contains("Regular"):
		material.albedo_color = data["skin"]
		material.roughness = 0.85
	elif id.contains("Hair"):
		material.albedo_color = Color(0.55, 0.55, 0.58)
	else:
		material.albedo_color = data["cloth"]
	return material


func _mark_layer(item: Node) -> void:
	for node in item.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_layer_mask_value(CHARACTER_LAYER, true)


func activate(at: Vector3, start_aware: bool) -> void:
	active = true
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	position = at
	_home = at
	_patrol = at
	_waypoint = at
	_dead_for = 0.0
	freeze = 0.0
	velocity = Vector3.ZERO
	_collider.disabled = false
	fighter.revive()
	brain.reset(start_aware)
	if target:
		_last_seen = target.position
		var to := target.position - at
		_visual.rotation.y = atan2(to.x, to.z) if start_aware else _rng.randf() * TAU
	_play_loop(data["idle"], 1.0)
	_status.show_statuses(fighter)


func deactivate() -> void:
	active = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	if _collider:
		_collider.disabled = true


func alive() -> bool:
	return active and fighter.state != &"dead"


func facing() -> float:
	return _visual.rotation.y


## Denetim için: üstünde etki görüntüsü olan parçalar.
func _meshes_overlay() -> Array:
	return _visual.find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: Node) -> bool: return mesh.material_overlay != null)


func element_factor(element: String) -> float:
	return data["element"].get(element, 1.0)


## Uzaktan vurulan düşman saldıranı arar, yakınındakileri de uyarır.
func provoke() -> void:
	brain.alert()
	if target:
		_last_seen = target.position
	if squad:
		squad.raise_alarm(self)


func resists(move: String) -> bool:
	return Types.resists(data["poise"], fighter.state == &"attack", move)


func _play_loop(base: String, speed: float) -> void:
	var clip := base + "_Loop" if _animation.has_animation(base + "_Loop") else base
	_animation.speed_scale = speed
	if _animation.current_animation == clip:
		return
	var resource := _animation.get_animation(clip)
	if resource.loop_mode != Animation.LOOP_LINEAR:
		resource.loop_mode = Animation.LOOP_LINEAR
	_animation.play(clip, 0.25)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if freeze > 0.0:
		freeze -= delta
	else:
		fighter.update(delta)
	_status.show_statuses(fighter)
	if fighter.state == &"dead":
		_die(delta)
		return
	var order := _think(delta)
	_act(order, delta)
	if not _animator.apply(fighter, _animation, freeze > 0.0):
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed > 0.25:
			_play_loop(data["walk"], clampf(speed / (float(data["stride"]) * float(data["scale"])), 0.6, 1.7))
		else:
			_play_loop(data["idle"], 1.0)
	# Buzda yavaşlayanın animasyonu da ağırlaşır.
	if fighter.state == &"attack":
		_animation.speed_scale *= fighter.speed_factor()
	_show_warning()


func _die(delta: float) -> void:
	_animator.apply(fighter, _animation, freeze > 0.0)
	_collider.disabled = true
	_warning.visible = false
	velocity = Vector3.ZERO
	_dead_for += delta
	if _dead_for > SINK_AFTER:
		position.y -= delta * 0.45
	if _dead_for > REMOVE_AFTER:
		deactivate()


func _think(delta: float) -> Dictionary:
	if target == null or passive:
		return {"action": "hold", "move": ""}
	var to := target.position - position
	var distance := Vector2(to.x, to.z).length()
	var clear := nav.can_see(position, target.position)
	var angle := rad_to_deg(angle_difference(facing(), atan2(to.x, to.z)))
	var perceived := Brain.perceives(distance, angle, clear, data["sight"])
	var was_aware: bool = brain.aware
	var order: Dictionary = brain.decide(delta, {
		"distance": distance, "perceived": perceived, "clear_line": clear,
		"free": fighter.state == &"free", "can_attack": squad == null or squad.may_attack(self),
		"target_alive": target.fighter.state != &"dead", "health_ratio": fighter.health / fighter.max_health,
	})
	if brain.aware and clear:
		_last_seen = target.position
	if brain.aware and not was_aware and squad:
		squad.raise_alarm(self)
	return order


func _face(direction: Vector3, rate: float, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-rate * delta))


func _toward(point: Vector3, delta: float) -> Vector3:
	_path_left -= delta
	if _path_left <= 0.0 or position.distance_to(_waypoint) < 0.3:
		_path_left = PATH_EVERY
		_waypoint = nav.next_point(position, point)
	var to := _waypoint - position
	to.y = 0.0
	return to.normalized() if to.length() > 0.1 else Vector3.ZERO


## Birbirinin içine girmemeleri için yakındakilerden uzaklaşma.
func _spread() -> Vector3:
	var push := Vector3.ZERO
	if squad == null:
		return push
	for other: CharacterBody3D in squad.enemies:
		if other == self or not other.alive():
			continue
		var away := position - other.position
		var distance := away.length()
		if distance < 1.3 and distance > 0.01:
			push += away / distance * (1.3 - distance)
	return push


func _act(order: Dictionary, delta: float) -> void:
	var wanted := Vector3.ZERO
	var speed: float = data["speed"] * fighter.speed_factor()
	var to := target.position - position if target else Vector3.ZERO
	to.y = 0.0
	var direction := to.normalized()
	match order["action"]:
		"patrol":
			_patrol_wait -= delta
			if position.distance_to(_patrol) < 0.4:
				if _patrol_wait <= 0.0:
					_patrol_wait = _rng.randf_range(2.0, 4.5)
					_patrol = _home + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5))
					_path_left = 0.0
			elif _patrol_wait <= 1.5:
				wanted = _toward(_patrol, delta)
				speed = minf(speed, 1.1)
				_face(wanted, 6.0, delta)
		"search":
			if position.distance_to(_last_seen) > 0.8:
				wanted = _toward(_last_seen, delta)
				_face(wanted, 8.0, delta)
		"alert", "hold":
			if fighter.state == &"free":
				_face(to, 8.0, delta)
		"approach":
			wanted = _toward(target.position, delta)
			_face(wanted, 9.0, delta)
		"circle":
			var side := direction.cross(Vector3.UP) * float(brain.circle_side)
			var ring := clampf((to.length() - Brain.WAIT_RING) * 0.6, -0.6, 0.6)
			if data["ranged"]:
				ring = 0.0
			wanted = (side + direction * ring).normalized()
			if not nav.can_walk(position, position + wanted * 1.2):
				brain.circle_side = -brain.circle_side
			speed *= 0.45
			_face(to, 9.0, delta)
		"retreat":
			wanted = -direction
			# Arkası kapalıysa yana kaçar.
			if not nav.can_walk(position, position + wanted * 1.5) or maxf(absf(position.x), absf(position.z)) > 13.5:
				wanted = direction.cross(Vector3.UP) * float(brain.circle_side)
			speed *= 0.75
			_face(to, 9.0, delta)
		"attack":
			fighter.start_move(order["move"])

	if fighter.state == &"attack":
		var move: Dictionary = Rules.MOVES[fighter.move]
		# Hazırlığın ilk bölümünde nişan alır; sonra yönü kilitlenir (yana kaçınma işe yarar).
		if fighter.time < float(move["hit_start"]) * 0.6:
			_face(to, 10.0, delta)
		var lunging: bool = fighter.time > float(move["hit_start"]) - 0.25 and fighter.time < float(move["hit_start"])
		velocity = Vector3(sin(facing()), 0, cos(facing())) * float(move["lunge"]) if lunging and to.length() > 1.2 else Vector3.ZERO
	elif fighter.state == &"free":
		velocity = velocity.move_toward((wanted + _spread()).limit_length(1.0) * speed, 14.0 * delta)
	else:
		velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
	if freeze > 0.0:
		return
	velocity.y = 0.0
	move_and_slide()
	position.y = 0.0


func _show_warning() -> void:
	var show: bool = fighter.winding_up()
	_warning.visible = show
	if not show:
		return
	var blockable: bool = Rules.MOVES[fighter.move].get("blockable", true)
	_warning.text = "!" if blockable else "!!"
	_warning.modulate = Color(1.0, 0.65, 0.15) if blockable else Color(1.0, 0.05, 0.05)
