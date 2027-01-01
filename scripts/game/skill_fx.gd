extends Node3D
## Yetenek efektleri: ateş halkası, buz dikenleri, şimşek. Hepsi açılışta bir kez kurulur.

const Kit := preload("res://scripts/world/dungeon_kit.gd")

const SPIKES := 20
const RING_TIME := 0.55
const BOLT_LINGER := 0.3
const RINGS := 3

var _rings: Array[Dictionary] = []
var _next_ring := 0
var _meteor: Node3D
var _meteor_left := 0.0
var _meteor_time := 1.0
var _meteor_to := Vector3.ZERO
var _sparks: CPUParticles3D
var _flames: CPUParticles3D
var _mist: CPUParticles3D
var _spikes: Array[MeshInstance3D] = []
var _spike_data: Array[Dictionary] = []
var _flash: OmniLight3D
var _bolt: MeshInstance3D
var _bolt_mesh := ImmediateMesh.new()
var _points: Array[Vector3] = []

var _frost_time := 99.0
var _flash_time := 99.0
var _flash_length := 0.4
var _flash_energy := 3.0
var _bolt_left := 0.0
var _jitter_in := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_build_rings()
	_build_meteor()
	_sparks = _burst(36, 0.5, [Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.0)], 0.3)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.5
	_sparks.direction = Vector3.UP
	_sparks.spread = 85.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 6.0
	_sparks.gravity = Vector3(0, -6.0, 0)
	_flames = _burst(40, 0.55, [Color(1.0, 0.7, 0.25, 0.55), Color(0.95, 0.3, 0.03, 0.45), Color(0.4, 0.02, 0.0, 0.0)], 0.2)
	_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_flames.emission_ring_axis = Vector3.UP
	_flames.emission_ring_radius = 2.4
	_flames.emission_ring_inner_radius = 1.6
	_flames.emission_ring_height = 0.2
	_flames.direction = Vector3.UP
	_flames.spread = 25.0
	_flames.initial_velocity_min = 0.8
	_flames.initial_velocity_max = 2.8
	_flames.gravity = Vector3(0, 1.5, 0)
	_mist = _burst(30, 0.9, [Color(0.6, 0.85, 1.0, 0.18), Color(0.35, 0.6, 1.0, 0.12), Color(0.2, 0.3, 0.8, 0.0)], 0.55)
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_mist.emission_box_extents = Vector3(0.9, 0.15, 2.3)
	_mist.direction = Vector3.UP
	_mist.spread = 60.0
	_mist.initial_velocity_min = 0.2
	_mist.initial_velocity_max = 1.0
	_mist.gravity = Vector3.ZERO
	_build_spikes()
	_flash = OmniLight3D.new()
	_flash.omni_range = 7.0
	_flash.shadow_enabled = false
	_flash.visible = false
	add_child(_flash)
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _bolt_mesh
	_bolt.material_override = _glow_material()
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)


func _glow_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	return material


func _ramp(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray(colors)
	return gradient


func _burst(amount: int, life: float, colors: Array, size: float) -> CPUParticles3D:
	var material := _glow_material()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_texture = Kit._soft_dot(64)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = quad
	particles.amount = amount
	particles.lifetime = life
	particles.one_shot = true
	particles.explosiveness = 0.85
	particles.emitting = false
	particles.local_coords = false
	particles.color_ramp = _ramp(colors)
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size * 1.3
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _build_rings() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float progress = 0.0;
uniform float power = 1.0;
uniform vec3 outer : source_color;
uniform vec3 core : source_color;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float wave = sin(a * 9.0 + TIME * 16.0) * 0.05 + sin(a * 17.0 - TIME * 11.0) * 0.035;
	float edge = 0.18 + 0.72 * (1.0 - pow(1.0 - progress, 3.0));
	float ring = smoothstep(0.26, 0.0, abs(r + wave - edge));
	float inner = smoothstep(edge, 0.0, r) * 0.25;
	float fade = 1.0 - progress * progress;
	ALBEDO = mix(outer, core, ring * ring) * 1.4;
	ALPHA = clamp(ring + inner, 0.0, 1.0) * fade * power;
}
"""
	var quad := QuadMesh.new()
	quad.size = Vector2(6.6, 6.6)
	quad.orientation = PlaneMesh.FACE_Y
	for i in RINGS:
		var material := ShaderMaterial.new()
		material.shader = shader
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		_rings.append({"node": node, "material": material, "time": 99.0})


## radius: halkanın en geniş yarıçapı (m).
## power: parlaklık (1: tam). Geniş ve açık renkli halkalar zemini beyazlatmasın diye kısılır.
func _show_ring(at: Vector3, radius: float, outer: Color, core: Color, power: float = 1.0) -> void:
	var ring := _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RINGS
	var node: MeshInstance3D = ring["node"]
	node.position = at + Vector3(0, 0.06, 0)
	node.scale = Vector3.ONE * radius / 3.0
	node.visible = true
	ring["time"] = 0.0
	(ring["material"] as ShaderMaterial).set_shader_parameter("outer", outer)
	(ring["material"] as ShaderMaterial).set_shader_parameter("core", core)
	(ring["material"] as ShaderMaterial).set_shader_parameter("power", power)


func _build_meteor() -> void:
	_meteor = Node3D.new()
	var core := SphereMesh.new()
	core.radius = 0.35
	core.height = 0.7
	core.radial_segments = 10
	core.rings = 6
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.75, 0.35)
	core.material = hot
	var glow := _glow_material()
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.vertex_color_use_as_albedo = false
	glow.albedo_color = Color(1.0, 0.35, 0.05, 0.7)
	glow.albedo_texture = Kit._soft_dot(64)
	var halo := QuadMesh.new()
	halo.size = Vector2(2.0, 2.0)
	halo.material = glow
	for mesh: Mesh in [core, halo]:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_meteor.add_child(instance)
	_meteor.visible = false
	add_child(_meteor)


func _build_spikes() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.8, 1.0, 0.88)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.3
	material.roughness = 0.08
	material.emission_enabled = true
	material.emission = Color(0.15, 0.45, 0.95)
	material.emission_energy_multiplier = 0.9
	material.rim_enabled = true
	material.rim = 1.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.16
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	cone.material = material
	for i in SPIKES:
		var spike := MeshInstance3D.new()
		spike.mesh = cone
		spike.visible = false
		add_child(spike)
		_spikes.append(spike)
		_spike_data.append({"at": Vector3.ZERO, "size": 1.0, "delay": 0.0, "basis": Basis()})


func _light(at: Vector3, color: Color, energy: float, length: float) -> void:
	_flash.position = at + Vector3(0, 1.4, 0)
	_flash.light_color = color
	_flash_energy = energy
	_flash_length = length
	_flash_time = 0.0
	_flash.light_energy = energy
	_flash.visible = true


## Kor Girdabı: oyuncunun çevresinde yayılan ateş.
func ember(at: Vector3) -> void:
	_show_ring(at, 3.0, Color(0.85, 0.1, 0.0), Color(1.0, 0.65, 0.2))
	_flames.position = at + Vector3(0, 0.2, 0)
	_flames.restart()
	_light(at, Color(1.0, 0.48, 0.12), 1.8, 0.55)


## Buz Yarığı: baktığı yöne doğru sırayla fışkıran dikenler.
func frost(at: Vector3, yaw: float) -> void:
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	for i in SPIKES:
		var distance := 0.9 + 4.2 * float(i) / (SPIKES - 1)
		var across := _rng.randf_range(-1.0, 1.0) * distance * 0.34
		var lean := Vector3(across * 0.14, 1.0, 0.0).normalized()
		var up := (Vector3.UP + forward * _rng.randf_range(0.1, 0.45) + side * lean.x).normalized()
		var turn := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _rng.randf() * TAU)
		_spike_data[i] = {"at": at + forward * distance + side * across, "size": _rng.randf_range(0.6, 1.0) + distance * 0.09,
			"delay": distance / 20.0, "basis": turn}
	_frost_time = 0.0
	_mist.position = at + forward * 2.8 + Vector3(0, 0.25, 0)
	_mist.rotation.y = yaw
	_mist.restart()
	_light(at + forward * 2.5, Color(0.4, 0.7, 1.0), 1.6, 0.6)


## Buz Halkası: her yöne dışa yatık dikenler.
func nova(at: Vector3) -> void:
	for i in SPIKES:
		var angle := TAU * i / SPIKES
		var out := Vector3(sin(angle), 0, cos(angle))
		var distance := 2.0 if i % 2 == 0 else 3.1
		var up := (Vector3.UP + out * 0.6).normalized()
		_spike_data[i] = {"at": at + out * distance, "size": _rng.randf_range(0.6, 0.95), "delay": distance / 22.0,
			"basis": Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, _rng.randf() * TAU)}
	_frost_time = 0.0
	_show_ring(at, 3.9, Color(0.08, 0.22, 0.7), Color(0.35, 0.65, 0.95), 0.45)
	_light(at, Color(0.4, 0.7, 1.0), 0.8, 0.6)


## Göktaşı gökten hedefe iner; patlamayı explode yapar.
func meteor(at: Vector3, time: float) -> void:
	_meteor_to = at + Vector3(0, 0.3, 0)
	_meteor_time = time
	_meteor_left = time
	_meteor.position = _meteor_to + Vector3(-2.0, 7.0, -2.0)
	_meteor.visible = true


func explode(at: Vector3, radius: float, color: Color) -> void:
	_show_ring(at, radius, color.darkened(0.35), color.lightened(0.15), 0.7)
	_sparks.position = at + Vector3(0, 0.4, 0)
	_sparks.color = color
	_sparks.restart()
	_light(at, color, 1.8, 0.45)


## Zincir Şimşek: noktaların arasında bir an görünen ışın.
func arc(points: Array[Vector3]) -> void:
	_points = []
	for i in points.size() - 1:
		for step in 4:
			_points.append(points[i].lerp(points[i + 1], step / 4.0))
	_points.append(points[-1])
	_bolt_left = BOLT_LINGER
	_jitter_in = 0.0
	_light(points[mini(1, points.size() - 1)], Color(0.65, 0.6, 1.0), 2.0, 0.45)


## Şimşek: atılma boyunca her karede çağrılır; iz oyuncunun ardından uzar.
func bolt(from: Vector3, to: Vector3) -> void:
	if _bolt_left <= 0.0:
		_points = [from]
		_light(from, Color(0.65, 0.6, 1.0), 2.0, 0.5)
	if _points.is_empty() or _points[-1].distance_to(to) > 0.35:
		_points.append(to)
	_flash.position = to + Vector3(0, 1.4, 0)
	_bolt_left = BOLT_LINGER


func _draw_bolt() -> void:
	_bolt_mesh.clear_surfaces()
	if _bolt_left <= 0.0 or _points.size() < 2:
		return
	var fade := clampf(_bolt_left / BOLT_LINGER, 0.0, 1.0)
	for strand in 3:
		var path: Array[Vector3] = []
		for i in _points.size():
			var shake := 0.0 if i == 0 else 0.09 + 0.07 * strand
			path.append(_points[i] + Vector3(_rng.randf_range(-shake, shake), 0.9 + _rng.randf_range(-shake, shake),
				_rng.randf_range(-shake, shake)))
		_ribbon(path, 0.08, Color(0.45, 0.35, 1.0, 0.4 * fade))
		_ribbon(path, 0.022, Color(0.92, 0.92, 1.0, fade))


func _ribbon(path: Array[Vector3], width: float, color: Color) -> void:
	_bolt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in path.size():
		var ahead := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side := ahead.cross(Vector3.UP).normalized() * width
		_bolt_mesh.surface_set_color(color)
		_bolt_mesh.surface_add_vertex(path[i] + side)
		_bolt_mesh.surface_set_color(color)
		_bolt_mesh.surface_add_vertex(path[i] - side)
	_bolt_mesh.surface_end()


## Gölgelendiriciler savaşın ortasında değil açılışta derlensin: zeminin altında bir kez oynatılır.
func warm_up(at: Vector3) -> void:
	var below := at - Vector3(0, 2.5, 0)
	ember(below)
	frost(below, 0.0)
	bolt(below, below + Vector3(1.5, 0, 0))
	bolt(below, below + Vector3(3.0, 0, 0))
	meteor(below, 0.1)
	explode(below, 2.0, Color(0.6, 0.4, 1.0))


func _process(delta: float) -> void:
	for ring in _rings:
		var node: MeshInstance3D = ring["node"]
		if not node.visible:
			continue
		ring["time"] += delta
		node.visible = ring["time"] < RING_TIME
		(ring["material"] as ShaderMaterial).set_shader_parameter("progress", clampf(ring["time"] / RING_TIME, 0.0, 1.0))
	if _meteor.visible:
		_meteor_left -= delta
		var fallen := 1.0 - clampf(_meteor_left / _meteor_time, 0.0, 1.0)
		_meteor.position = (_meteor_to + Vector3(-2.0, 7.0, -2.0)).lerp(_meteor_to, fallen * fallen)
		_meteor.visible = _meteor_left > 0.0
	_update_spikes(delta)
	_flash_time += delta
	if _flash.visible:
		_flash.light_energy = _flash_energy * clampf(1.0 - _flash_time / _flash_length, 0.0, 1.0)
		_flash.visible = _flash_time < _flash_length
	if _bolt_left > 0.0:
		_bolt_left -= delta
		_jitter_in -= delta
		if _jitter_in <= 0.0 or _bolt_left <= 0.0:
			_jitter_in = 0.04
			_draw_bolt()


func _update_spikes(delta: float) -> void:
	if _frost_time > 2.0:
		return
	_frost_time += delta
	for i in SPIKES:
		var data := _spike_data[i]
		var age: float = _frost_time - data["delay"]
		var spike := _spikes[i]
		var grow := clampf(age / 0.08, 0.0, 1.0) * clampf((1.15 - age) / 0.3, 0.0, 1.0)
		spike.visible = grow > 0.01
		if spike.visible:
			var size: float = data["size"]
			var turn: Basis = data["basis"]
			spike.transform = Transform3D(turn * Basis.from_scale(Vector3(size, size * grow, size)),
				(data["at"] as Vector3) + turn.y * size * grow * 0.45)
