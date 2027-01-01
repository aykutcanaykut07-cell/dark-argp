extends Node3D
## Oyuncunun mermileri: büyü küresi ve fırlatma bıçağı. Havuz baştan kurulur.

const Kit := preload("res://scripts/world/dungeon_kit.gd")
const Rules := preload("res://scripts/combat/combat_rules.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Weapon := preload("res://scripts/game/weapon.gd")

const POOL := 16
const LIFE := 0.9
## look -> [bıçak ölçeği (0: yok), çekirdek yarıçapı, hale boyu, çarpma payı]
const LOOKS := {
	"orb": [0.0, 0.11, 0.7, 0.25],
	"big_orb": [0.0, 0.24, 1.5, 0.45],
	"knife": [2.2, 0.0, 0.0, 0.2],
	"big_knife": [2.8, 0.0, 0.5, 0.35],
}
const VIOLET := Color(0.6, 0.4, 1.0)
const STEEL := Color(0.75, 0.8, 0.9)

var obstacles: Array[Vector3] = []

var _shots: Array[Dictionary] = []
var _materials := {}
var _core := SphereMesh.new()
var _halo := QuadMesh.new()
var _streak := QuadMesh.new()
var _warm := 0


func _ready() -> void:
	_core.radius = 1.0
	_core.height = 2.0
	_core.radial_segments = 10
	_core.rings = 6
	_halo.size = Vector2.ONE
	_streak.size = Vector2.ONE
	_streak.orientation = PlaneMesh.FACE_Y
	for i in POOL:
		var node := Node3D.new()
		var core := MeshInstance3D.new()
		core.mesh = _core
		var halo := MeshInstance3D.new()
		halo.mesh = _halo
		var spin := Node3D.new()
		var knife: Node3D = Weapon.KNIFE.instantiate()
		# Kabza orijinde, namlu +Y: ortasından dönsün ve uçuş yönüne yatsın.
		knife.position = Vector3(0, -0.09, 0)
		spin.add_child(knife)
		Weapon._metal(knife)
		# Bıçağın arkasındaki ince iz: karanlıkta yönü ve yolu okunsun.
		var streak := MeshInstance3D.new()
		streak.mesh = _streak
		streak.position = Vector3(0, 0, -0.6)
		streak.scale = Vector3(0.14, 1.0, 1.2)
		for part: Node3D in [core, halo, spin, streak]:
			node.add_child(part)
		for mesh: Node in node.find_children("*", "MeshInstance3D", true, false) + [core, halo, streak]:
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mesh as MeshInstance3D).set_layer_mask_value(2, true)
		node.visible = false
		add_child(node)
		_shots.append({"node": node, "core": core, "halo": halo, "spin": spin, "streak": streak,
			"active": false})


## Renk başına tek malzeme takımı: çekirdek, hale, iz.
func _pair(color: Color) -> Array:
	if not _materials.has(color):
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = color.lightened(0.65)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glow.billboard_keep_scale = true
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.albedo_color = Color(color, 0.65)
		glow.albedo_texture = Kit._soft_dot(64)
		var trail := glow.duplicate() as StandardMaterial3D
		trail.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		trail.cull_mode = BaseMaterial3D.CULL_DISABLED
		trail.albedo_color = Color(color, 0.8)
		_materials[color] = [hot, glow, trail]
	return _materials[color]


static func color_of(move: String) -> Color:
	if Skills.DATA.has(move):
		return Skills.DATA[move]["color"]
	return VIOLET if Rules.MOVES[move]["shot"]["look"].ends_with("orb") else STEEL


func _show(shot: Dictionary, look: String, color: Color) -> void:
	var shape: Array = LOOKS[look]
	var pair := _pair(color)
	var core: MeshInstance3D = shot["core"]
	core.visible = shape[1] > 0.0
	core.material_override = pair[0]
	core.scale = Vector3.ONE * maxf(shape[1], 0.001)
	var halo: MeshInstance3D = shot["halo"]
	halo.visible = shape[2] > 0.0
	halo.material_override = pair[1]
	halo.scale = Vector3.ONE * maxf(shape[2], 0.001)
	var streak: MeshInstance3D = shot["streak"]
	streak.visible = shape[0] > 0.0
	streak.material_override = pair[2]
	var spin: Node3D = shot["spin"]
	spin.visible = shape[0] > 0.0
	spin.scale = Vector3.ONE * maxf(shape[0], 0.001)
	(shot["node"] as Node3D).visible = true


func active_count() -> int:
	return _shots.filter(func(shot: Dictionary) -> bool: return shot["active"]).size()


## struck: aynı atıştaki mermiler bir hedefe bir kez vursun diye ortaktır.
func launch(from: Vector3, direction: Vector3, move: String, struck: Dictionary) -> void:
	var data: Dictionary = Rules.MOVES[move]["shot"]
	for shot in _shots:
		if shot["active"]:
			continue
		shot["active"] = true
		shot["move"] = move
		shot["struck"] = struck
		shot["position"] = from
		shot["start"] = from
		shot["velocity"] = direction * float(data["speed"])
		shot["left"] = LIFE
		shot["pierce"] = data.get("pierce", false)
		shot["splash"] = float(data.get("splash", 0.0))
		shot["radius"] = LOOKS[data["look"]][3]
		var node: Node3D = shot["node"]
		node.position = from
		node.rotation.y = atan2(direction.x, direction.z)
		_show(shot, data["look"], color_of(move))
		return


func _stop(shot: Dictionary) -> void:
	shot["active"] = false
	(shot["node"] as Node3D).visible = false


func clear() -> void:
	for shot in _shots:
		if shot["active"]:
			_stop(shot)


## İlerletir; vuruşları döndürür: {"victim", "move", "from", "at"}. Patlayan mermide victim boş olabilir.
func advance(delta: float, targets: Array[CharacterBody3D]) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for shot in _shots:
		if not shot["active"]:
			continue
		var velocity: Vector3 = shot["velocity"]
		var at: Vector3 = shot["position"] + velocity * delta
		shot["position"] = at
		shot["left"] -= delta
		(shot["node"] as Node3D).position = at
		(shot["spin"] as Node3D).rotation.x += delta * 26.0
		var ended: bool = shot["left"] <= 0.0 or maxf(absf(at.x), absf(at.z)) > 15.0
		for circle in obstacles:
			if Vector2(at.x, at.z).distance_to(Vector2(circle.x, circle.y)) < circle.z:
				ended = true
		var struck: Dictionary = shot["struck"]
		for victim in targets:
			if not victim.alive() or struck.has(victim):
				continue
			var flat := Vector2(at.x - victim.global_position.x, at.z - victim.global_position.z)
			if flat.length() >= float(shot["radius"]) + victim.body_radius:
				continue
			struck[victim] = true
			if shot["splash"] <= 0.0:
				hits.append({"victim": victim, "move": shot["move"], "from": shot["start"], "at": at})
			if not shot["pierce"]:
				ended = true
				break
		if ended:
			if shot["splash"] > 0.0:
				hits.append({"victim": null, "move": shot["move"], "from": shot["start"], "at": at})
			_stop(shot)
	return hits


## Malzemeler açılışta zeminin altında birkaç kare çizilir: ilk atışta takılmasın.
func warm_up(at: Vector3) -> void:
	var looks := [["orb", VIOLET], ["knife", STEEL]]
	for id: String in Skills.DATA:
		looks.append(["big_orb", Skills.DATA[id]["color"]])
	for i in mini(looks.size(), POOL):
		_show(_shots[i], looks[i][0], looks[i][1])
		(_shots[i]["node"] as Node3D).position = at - Vector3(0, 2.0, 0)
	_warm = 5


func _process(_delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			for shot in _shots:
				if not shot["active"]:
					(shot["node"] as Node3D).visible = false
