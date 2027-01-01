extends SkeletonModifier3D
## Saldırı sürerken yürünüyorsa bacaklar yürüyüş klibinden gelir; gövde saldırıyı sürdürür.

const LEGS := ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const SPINE := "spine_01"
## Karışım hızı (1/sn).
const BLEND := 10.0
## Bacaklar gövdeye göre en fazla bu kadar döner.
const MAX_TWIST := 1.3

var animation: AnimationPlayer
var walk_clip := ""
var jog_clip := ""
## 1: bacaklar yürür, 0: klip olduğu gibi kalır.
var wanted := 0.0
## Hareket yönü ile bakış yönü arasındaki açı (radyan) ve hız (m/sn).
var angle := 0.0
var speed := 0.0
var weight := 0.0
var phase := 0.0
var clip := ""

## Klip -> {kemik adı: [dönüş izi, konum izi]}.
var _tracks := {}


## x: bacakların döneceği açı, y: klibin yönü (geri giderken -1).
static func leg_pose(heading: float) -> Vector2:
	var value := wrapf(heading, -PI, PI)
	if absf(value) > PI * 0.5 + 0.05:
		return Vector2(clampf(value - signf(value) * PI, -MAX_TWIST, MAX_TWIST), -1.0)
	return Vector2(clampf(value, -MAX_TWIST, MAX_TWIST), 1.0)


func _tracks_for(id: String) -> Dictionary:
	if not _tracks.has(id):
		var found := {}
		var source := animation.get_animation(id)
		for track in source.get_track_count():
			var bone := String(source.track_get_path(track).get_concatenated_subnames())
			if not LEGS.has(bone):
				continue
			if not found.has(bone):
				found[bone] = [-1, -1]
			match source.track_get_type(track):
				Animation.TYPE_ROTATION_3D:
					found[bone][0] = track
				Animation.TYPE_POSITION_3D:
					found[bone][1] = track
		_tracks[id] = found
	return _tracks[id]


func _process_modification_with_delta(delta: float) -> void:
	weight = move_toward(weight, wanted, BLEND * delta)
	if weight <= 0.0 or animation == null:
		return
	var skeleton := get_skeleton()
	var spine := skeleton.find_bone(SPINE)
	var pelvis := skeleton.find_bone("pelvis")
	if spine < 0 or pelvis < 0:
		return
	var pose := leg_pose(angle)
	clip = walk_clip if speed < 2.0 else jog_clip
	var reference := 1.25 if speed < 2.0 else 3.8
	var source := animation.get_animation(clip)
	phase = fposmod(phase + delta * clampf(speed / reference, 0.6, 1.6) * pose.y, source.length)
	# Gövdenin saldırı klibindeki duruşu korunur.
	var torso := skeleton.get_bone_global_pose(spine).basis.get_rotation_quaternion()
	var tracks := _tracks_for(clip)
	for bone: String in tracks:
		var index := skeleton.find_bone(bone)
		var rotation_track: int = tracks[bone][0]
		var position_track: int = tracks[bone][1]
		if rotation_track >= 0:
			var turn := source.rotation_track_interpolate(rotation_track, phase)
			skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(turn, weight))
		if position_track >= 0:
			var at := source.position_track_interpolate(position_track, phase)
			skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index).lerp(at, weight))
	var up := (skeleton.global_transform.basis.inverse() * Vector3.UP).normalized()
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(pelvis)).basis.get_rotation_quaternion()
	var hips := Quaternion(up, pose.x * weight) * skeleton.get_bone_global_pose(pelvis).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(pelvis, parent.inverse() * hips)
	skeleton.set_bone_pose_rotation(spine, hips.inverse() * torso)
