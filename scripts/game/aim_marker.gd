extends Node3D
## Kilitlenen rakibin ayağında ince halka; sürükleyerek nişan alırken yerde yön oku.

const COLOR := Color(1.0, 0.78, 0.35, 0.75)

var ring := MeshInstance3D.new()
var arrow := MeshInstance3D.new()


func _ready() -> void:
	top_level = true
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = COLOR
	var torus := TorusMesh.new()
	torus.inner_radius = 0.56
	torus.outer_radius = 0.62
	torus.rings = 32
	torus.ring_segments = 4
	torus.material = material
	ring.mesh = torus
	# +Z yönünü gösteren ince sap ve uç.
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for point: Vector2 in [
		Vector2(-0.05, 0.7), Vector2(0.05, 0.7), Vector2(0.05, 2.2),
		Vector2(-0.05, 0.7), Vector2(0.05, 2.2), Vector2(-0.05, 2.2),
		Vector2(-0.24, 2.2), Vector2(0.24, 2.2), Vector2(0.0, 2.7),
	]:
		shape.surface_add_vertex(Vector3(point.x, 0.0, point.y))
	shape.surface_end()
	arrow.mesh = shape
	for node: MeshInstance3D in [ring, arrow]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)


## target null ise halka, direction sıfır ise ok gizlenir.
func show_aim(target: Node3D, from: Vector3, direction: Vector3) -> void:
	ring.visible = target != null
	if target:
		ring.position = Vector3(target.global_position.x, 0.06, target.global_position.z)
	arrow.visible = direction != Vector3.ZERO
	if arrow.visible:
		arrow.position = Vector3(from.x, 0.07, from.z)
		arrow.rotation.y = atan2(direction.x, direction.z)
