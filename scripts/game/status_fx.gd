extends Node3D
## Bir düşmanın üstündeki yanma, buz ve çarpılma görüntüsü. Malzemeler hepsinde ortaktır.

const Kit := preload("res://scripts/world/dungeon_kit.gd")

const TINTS := {
	"burn": Color(1.0, 0.36, 0.05),
	"chill": Color(0.3, 0.7, 1.0),
	"shock": Color(0.7, 0.55, 1.0),
}

static var _overlays := {}
static var _quad: QuadMesh

var _particles := {}
var _meshes: Array[Node] = []
var _shown := ""


static func _overlay(id: String) -> ShaderMaterial:
	if not _overlays.has(id):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform vec4 tint : source_color;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tint.rgb * (rim * 0.9 + 0.035) * (0.85 + 0.15 * sin(TIME * 14.0));
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("tint", TINTS[id])
		_overlays[id] = material
	return _overlays[id]


static func _dot() -> QuadMesh:
	if _quad == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.albedo_texture = Kit._soft_dot(64)
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
		_quad.material = material
	return _quad


func setup(model: Node) -> void:
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	_particles["burn"] = _emitter("burn", 10, 0.6, Vector3.UP, 0.6, 1.6, Vector3(0, 1.5, 0), 0.12)
	_particles["chill"] = _emitter("chill", 8, 0.9, Vector3.UP, 0.1, 0.4, Vector3(0, -0.5, 0), 0.08)
	_particles["shock"] = _emitter("shock", 9, 0.22, Vector3.UP, 1.0, 2.6, Vector3.ZERO, 0.07)


func _emitter(id: String, amount: int, life: float, direction: Vector3, slow: float, fast: float,
		gravity: Vector3, size: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.mesh = _dot()
	particles.amount = amount
	particles.lifetime = life
	particles.emitting = false
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.28, 0.55, 0.28)
	particles.direction = direction
	particles.spread = 180.0 if id == "shock" else 25.0
	particles.initial_velocity_min = slow
	particles.initial_velocity_max = fast
	particles.gravity = gravity
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size * 1.4
	particles.color = Color(TINTS[id], 0.6)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position.y = 1.0
	add_child(particles)
	return particles


## Her karede çağrılır; yalnız değişince malzeme değiştirilir.
func show_statuses(fighter: RefCounted) -> void:
	var alive: bool = fighter.state != &"dead"
	var active := {"burn": fighter.burn_left > 0.0, "chill": fighter.chill_left > 0.0, "shock": fighter.shock_left > 0.0}
	var main := ""
	for id: String in ["chill", "burn", "shock"]:
		var on: bool = alive and active[id]
		var particles: CPUParticles3D = _particles[id]
		if particles.emitting != on:
			particles.emitting = on
		if on:
			main = id
	if main == _shown:
		return
	_shown = main
	for mesh in _meshes:
		if is_instance_valid(mesh):
			(mesh as MeshInstance3D).material_overlay = null if main.is_empty() else _overlay(main)
