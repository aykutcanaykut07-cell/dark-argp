extends Node3D
## Ateş topları. Baştan kurulan küçük bir havuz; savaşta yeni düğüm üretilmez.

const Kit := preload("res://scripts/world/dungeon_kit.gd")
const POOL := 6
const SPEED := 8.0
const LIFE := 3.0
const RADIUS := 0.3
const REFLECT_DAMAGE := 30.0

var obstacles: Array[Vector3] = []

var _shots: Array[Dictionary] = []


func _ready() -> void:
	var core := SphereMesh.new()
	core.radius = 0.14
	core.height = 0.28
	core.radial_segments = 10
	core.rings = 6
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.75, 0.95)
	core.material = hot
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(0.85, 0.2, 0.9, 0.75)
	glow.albedo_texture = Kit._soft_dot(64)
	var halo := QuadMesh.new()
	halo.size = Vector2(1.0, 1.0)
	halo.material = glow
	for i in POOL:
		var node := Node3D.new()
		for mesh: Mesh in [core, halo]:
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(instance)
		node.visible = false
		add_child(node)
		_shots.append({"index": i, "node": node, "active": false, "position": Vector3.ZERO,
			"velocity": Vector3.ZERO, "left": 0.0, "damage": 0.0, "owner": null, "returned": false, "passed": false,
			"victim": null})


func active_shots() -> Array[Dictionary]:
	return _shots.filter(func(shot: Dictionary) -> bool: return shot["active"])


func launch(from: Vector3, at: Vector3, damage: float, caster: Node) -> void:
	for shot in _shots:
		if shot["active"]:
			continue
		shot["active"] = true
		shot["returned"] = false
		shot["passed"] = false
		shot["position"] = from
		shot["velocity"] = (at - from).normalized() * SPEED
		shot["left"] = LIFE
		shot["damage"] = damage
		shot["owner"] = caster
		(shot["node"] as Node3D).position = from
		(shot["node"] as Node3D).visible = true
		return


func stop(index: int) -> void:
	_shots[index]["active"] = false
	(_shots[index]["node"] as Node3D).visible = false


## Kaçınan oyuncuya bu top artık değmez.
func pass_through(index: int) -> void:
	_shots[index]["passed"] = true


## Karşı savunma: ateş topu atana geri döner.
func reflect(index: int, to: Vector3) -> void:
	var shot := _shots[index]
	shot["returned"] = true
	shot["velocity"] = (to - (shot["position"] as Vector3)).normalized() * SPEED * 1.4
	shot["left"] = LIFE
	shot["damage"] = REFLECT_DAMAGE


## İlerletir; birine değenleri döndürür.
func advance(delta: float, player: CharacterBody3D, targets: Array[CharacterBody3D]) -> Array[Dictionary]:
	var touched: Array[Dictionary] = []
	for shot in _shots:
		if not shot["active"]:
			continue
		var at: Vector3 = shot["position"] + (shot["velocity"] as Vector3) * delta
		shot["position"] = at
		shot["left"] -= delta
		(shot["node"] as Node3D).position = at
		var blocked: bool = shot["left"] <= 0.0 or maxf(absf(at.x), absf(at.z)) > 15.0
		for circle in obstacles:
			if Vector2(at.x, at.z).distance_to(Vector2(circle.x, circle.y)) < circle.z:
				blocked = true
		if blocked:
			stop(shot["index"])
			continue
		var candidates: Array = targets if shot["returned"] else ([] if shot["passed"] else [player])
		for victim: CharacterBody3D in candidates:
			if victim != player and not victim.alive():
				continue
			if victim == player and victim.fighter.state == &"dead":
				continue
			var flat := Vector2(at.x - victim.global_position.x, at.z - victim.global_position.z)
			if flat.length() < RADIUS + victim.body_radius:
				shot["victim"] = victim
				touched.append(shot)
				break
	return touched
