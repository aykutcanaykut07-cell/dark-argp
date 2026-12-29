extends RefCounted
## Fighter durumunu AnimationPlayer'a yansıtır. Oyuncu ve hedef ortak kullanır.

const Rules := preload("res://scripts/combat/combat_rules.gd")
## Blok klibinde kalkanın havada tutulduğu an (sn).
const BLOCK_HOLD := 0.35

## Blok klibi sınıfa göre değişir: büyücü elini öne uzatır.
var block_clip := "Sword_Block"
var block_speed := 1.6

var _serial := -1
var _recovering := false


## Savaş animasyonu oynuyorsa true; false iken hareket animasyonu sahibindedir.
func apply(fighter: RefCounted, animation: AnimationPlayer, frozen: bool) -> bool:
	if fighter.state == &"free":
		_serial = fighter.serial
		return false
	if fighter.serial != _serial:
		_serial = fighter.serial
		_recovering = false
		match fighter.state:
			&"attack":
				var data: Dictionary = Rules.MOVES[fighter.move]
				_start(animation, data["clip"], 0.08, data["speed"])
			&"dodge":
				_start(animation, "Roll", 0.06, 1.6)
			&"block":
				_start(animation, block_clip, 0.08, block_speed)
			&"hurt":
				_start(animation, "Hit_Chest", 0.05, 0.8)
			&"dead":
				_start(animation, "Death01", 0.1, 1.0)
	var speed := 1.0
	match fighter.state:
		&"attack":
			var data: Dictionary = Rules.MOVES[fighter.move]
			speed = data["speed"]
			if not _recovering and data["rec"] != "" and fighter.time >= data["swing"]:
				_recovering = true
				_start(animation, data["rec"], 0.08, speed)
		&"dodge":
			speed = 1.6
		&"block":
			var held := animation.current_animation == "Sword_Block" and animation.current_animation_position >= BLOCK_HOLD
			speed = 0.0 if held else block_speed
		&"hurt":
			speed = 0.8
	animation.speed_scale = 0.0 if frozen else speed
	return true


func _start(animation: AnimationPlayer, clip: String, blend: float, speed: float) -> void:
	if not animation.has_animation(clip):
		push_error("Animasyon bulunamadı: " + clip)
		return
	var resource := animation.get_animation(clip)
	# Aynı değeri yeniden yazmak bile animasyon önbelleğini yeniden kurdurur.
	if resource.loop_mode != Animation.LOOP_NONE:
		resource.loop_mode = Animation.LOOP_NONE
	animation.speed_scale = speed
	animation.play(clip, blend)
	animation.seek(0.0)
