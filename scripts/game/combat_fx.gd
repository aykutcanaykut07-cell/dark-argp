extends Node3D
## Hasar yazıları ve kıvılcımlar. Hepsi baştan bir kez kurulur ve yeniden kullanılır:
## her vuruşta yeni malzeme üretmek telefonda gölgelendiriciyi yeniden derletip takılma yaratır.

const Kit := preload("res://scripts/world/dungeon_kit.gd")
const LABELS := 12
const BURSTS := 8
const SPARKS := 20
const BURST_TIME := 0.5
## Açılışta her şey bu kadar kare neredeyse görünmez çizilir (ilk vuruşta takılmasın).
const WARMUP_FRAMES := 4

var _labels: Array[Label3D] = []
var _bursts: Array[CPUParticles3D] = []
var _tweens: Array[Tween] = []
var _burst_left: Array[float] = []
var _next_label := 0
var _next_burst := 0
var _warmup := WARMUP_FRAMES


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = Kit._soft_dot(32)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	# Renkler ekranda seçildiği gibi görünsün (aksi halde soluklaşır).
	material.vertex_color_is_srgb = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	quad.material = material

	for i in BURSTS:
		var burst := CPUParticles3D.new()
		burst.mesh = quad
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = SPARKS
		burst.lifetime = 0.35
		burst.direction = Vector3.UP
		burst.spread = 80.0
		burst.initial_velocity_min = 2.0
		burst.initial_velocity_max = 5.0
		burst.scale_amount_min = 0.4
		add_child(burst)
		_bursts.append(burst)
		_burst_left.append(0.0)

	for i in LABELS:
		var label := Label3D.new()
		label.outline_size = 14
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.visible = false
		add_child(label)
		_labels.append(label)
		_tweens.append(null)


## Kullanılan bütün yazı boyutları ve harfler açılışta bir kez çizilir.
func warm_up(at: Vector3) -> void:
	var sizes := [40, 48, 60, 84, 110]
	for i in sizes.size():
		var label := _labels[i]
		label.text = "0123456789!!- KAÇINDIN BLOK KARŞI SAVUNMA"
		label.font_size = sizes[i]
		label.modulate = Color(1, 1, 1, 0.01)
		label.outline_modulate = Color(0, 0, 0, 0.01)
		label.position = at
		label.visible = true
	for burst in _bursts:
		burst.color = Color(1, 1, 1, 0.01)
		burst.position = at
		burst.visible = true
		burst.restart()


func _process(delta: float) -> void:
	if _warmup > 0:
		_warmup -= 1
		if _warmup == 0:
			for label in _labels:
				label.visible = false
				label.outline_modulate = Color.BLACK
			for burst in _bursts:
				burst.emitting = false
				burst.visible = false
		return
	for i in _bursts.size():
		if _burst_left[i] > 0.0:
			_burst_left[i] -= delta
			if _burst_left[i] <= 0.0:
				_bursts[i].visible = false


func popup(at: Vector3, text: String, color: Color, size: int) -> void:
	var index := _next_label
	_next_label = (_next_label + 1) % LABELS
	if _tweens[index]:
		_tweens[index].kill()
	var label := _labels[index]
	label.text = text
	label.font_size = size
	label.modulate = color
	label.outline_modulate = Color.BLACK
	label.position = at + Vector3(randf_range(-0.2, 0.2), 0.2, 0)
	label.visible = true
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 0.8, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.hide)
	_tweens[index] = tween


func sparks(at: Vector3, color: Color) -> void:
	var index := _next_burst
	_next_burst = (_next_burst + 1) % BURSTS
	var burst := _bursts[index]
	burst.color = color
	burst.position = at
	burst.visible = true
	burst.restart()
	_burst_left[index] = BURST_TIME
