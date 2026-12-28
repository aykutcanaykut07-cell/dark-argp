extends RefCounted
## Kılıcı iskeletin sağ eline takar.

const SWORD := preload("res://assets/weapons/sword.gltf")
const BONES: Array[String] = ["hand_r", "DEF-hand.R", "DEF-hand_R"]


static func attach_sword(model: Node) -> Node3D:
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
		var sword: Node3D = SWORD.instantiate()
		# Kabza avucun içine gelsin; kılıç parmaklar yönünde uzanır.
		sword.position = Vector3(-0.01, 0.07, 0.0)
		holder.add_child(sword)
		return sword
	push_error("Sağ el kemiği bulunamadı")
	return null
