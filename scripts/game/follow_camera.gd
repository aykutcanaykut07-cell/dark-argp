extends Camera3D
## Karakteri yukarıdan çapraz izleyen kamera.

const PITCH := 0.87
const MIN_DISTANCE := 5.5
const MAX_DISTANCE := 14.0
const SMOOTHING := 8.0

var target: Node3D
var yaw := PI / 4.0
var distance := 9.0

var _shake := 0.0


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, MIN_DISTANCE, MAX_DISTANCE)


func snap() -> void:
	position = _wanted()
	look_at(target.position + Vector3(0, 1.0, 0))


func _wanted() -> Vector3:
	var offset := Vector3(0.0, sin(PITCH), cos(PITCH)) * distance
	return target.position + offset.rotated(Vector3.UP, yaw)


func _process(delta: float) -> void:
	if target == null:
		return
	position = position.lerp(_wanted(), 1.0 - exp(-SMOOTHING * delta))
	# Yumuşatma sırasında görüntü sallanmasın: açı sabit kalır.
	rotation = Vector3(-PITCH, yaw, 0.0)
	_shake = move_toward(_shake, 0.0, delta * 0.7)
	h_offset = randf_range(-_shake, _shake)
	v_offset = randf_range(-_shake, _shake)
