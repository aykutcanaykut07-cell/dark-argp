extends RefCounted
## Silahı iskeletin sağ eline takar.

const SWORD := preload("res://assets/weapons/sword.gltf")
const AXE := preload("res://assets/weapons/axe.gltf")
const KNIFE := preload("res://assets/weapons/knife.gltf")
const BONES: Array[String] = ["hand_r", "DEF-hand.R", "DEF-hand_R"]


static func attach_sword(model: Node) -> Node3D:
	return attach(model, SWORD, 1.0)


static func attach(model: Node, weapon: PackedScene, size: float) -> Node3D:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		push_error("Modelde iskelet yok")
		return null
	var skeleton: Skeleton3D = skeletons[0]
	for bone in BONES:
		if skeleton.find_bone(bone) < 0:
			continue
		var holder := BoneAttachment3D.new()
		skeleton.add_child(holder)
		holder.bone_name = bone
		var item: Node3D = weapon.instantiate()
		# Kabza avucun içine gelsin; silah parmaklar yönünde uzanır.
		item.position = Vector3(-0.01, 0.07, 0.0)
		item.scale = Vector3.ONE * size
		holder.add_child(item)
		_metal(item)
		return item
	push_error("Sağ el kemiği bulunamadı")
	return null


## Modeldeki köşe renkleri paketin kendi boyama gölgelendiricisi içindir; burada silahı
## turuncuya boyadıkları için kapatılır. Malzeme her modelde bir kez hazırlanır.
static var _materials := {}


static func _metal(item: Node) -> void:
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface)
			if not _materials.has(source):
				var material := source.duplicate() as StandardMaterial3D
				material.vertex_color_use_as_albedo = false
				material.metallic = 0.55
				material.roughness = 0.35
				_materials[source] = material
			mesh.set_surface_override_material(surface, _materials[source])
