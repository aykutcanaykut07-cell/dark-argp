extends MeshInstance3D
## Savuruş sırasında kılıcın arkasında kalan ışık izi.

const LIFE := 0.14
## Hızlı savuruşta köşeli görünmemesi için iki kare arası bölünür.
const STEPS := 4

var sword: Node3D
var emitting := false

var _points: Array = []
var _ribbon := ImmediateMesh.new()
var _previous := Transform3D.IDENTITY
var _was_emitting := false
var _delta := 0.0
## Açılışta birkaç kare görünmez çizilir: ilk savuruşta takılmasın.
var _warmup := 4


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material_override = material
	# Kılıcın kemiği karenin sonunda güncellenir; çizimden hemen önce okunur.
	RenderingServer.frame_pre_draw.connect(_rebuild)


func _process(delta: float) -> void:
	_delta += delta


func _rebuild() -> void:
	for point in _points:
		point[2] += _delta
	_delta = 0.0
	while not _points.is_empty() and _points[0][2] > LIFE:
		_points.pop_front()
	if emitting and sword:
		var now := sword.global_transform.orthonormalized()
		var steps := STEPS if _was_emitting else 1
		for i in range(1, steps + 1):
			var grip := _previous.interpolate_with(now, float(i) / steps) if _was_emitting else now
			_points.append([grip * Vector3(0, 0.25, 0), grip * Vector3(0, 0.84, 0), 0.0])
		_previous = now
	_was_emitting = emitting
	_ribbon.clear_surfaces()
	if _warmup > 0 and sword:
		_warmup -= 1
		var grip := sword.global_transform
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for height: float in [0.25, 0.84, 0.5]:
			_ribbon.surface_set_color(Color(1, 1, 1, 0.01))
			_ribbon.surface_add_vertex(grip * Vector3(0.05 if height == 0.5 else 0.0, height, 0))
		_ribbon.surface_end()
		return
	if _points.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in _points:
		var fade: float = 1.0 - point[2] / LIFE
		_ribbon.surface_set_color(Color(0.55, 0.65, 1.0, 0.0))
		_ribbon.surface_add_vertex(point[0])
		_ribbon.surface_set_color(Color(0.85, 0.9, 1.0, 0.55 * fade))
		_ribbon.surface_add_vertex(point[1])
	_ribbon.surface_end()
