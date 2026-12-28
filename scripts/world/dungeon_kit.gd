extends RefCounted
## Test sahnelerinin ortak zindan parçaları: ortam, oda, meşaleler, kıvılcımlar.

const Meshes := preload("res://scripts/world/dungeon_mesh.gd")
const FlameShader := preload("res://scripts/world/flame.gdshader")
const CRATE := preload("res://assets/props/Prop_Crate.gltf")
const VINES: Array[PackedScene] = [
	preload("res://assets/props/Prop_Vine1.gltf"),
	preload("res://assets/props/Prop_Vine2.gltf"),
	preload("res://assets/props/Prop_Vine4.gltf"),
]
## Duvar merkezlerinin oda merkezine uzaklığı; iç yüz 0.5 m içeridedir.
const WALL_AT := 15.5
## Kameranın karşısındaki duvarlar yüksek, kameraya yakın olanlar alçaktır.
const FAR_HEIGHT := 3.6
const NEAR_HEIGHT := 0.9
const PILLAR_RING := 7.5
## Sandık yerleri: (x, z, yükseklik katı, dönüş)
const CRATES := [
	[-13.9, -13.7, 0, 0.1], [-12.7, -13.9, 0, -0.3], [-13.5, -13.7, 1, 0.5], [-13.9, -12.5, 0, 0.35],
	[12.9, -13.8, 0, 0.6], [-13.8, 10.4, 0, -0.15], [-13.8, 11.6, 0, 0.2], [-13.8, 10.9, 1, -0.4],
	[3.0, -13.8, 0, 0.25], [13.9, 6.2, 0, -0.5],
]


## Yürüyüş engelleri, yukarıdan bakışta daire olarak: (x, z, yarıçap).
static func obstacles(with_crates: bool) -> Array[Vector3]:
	var circles: Array[Vector3] = []
	for i in 8:
		var angle := i * TAU / 8.0
		circles.append(Vector3(sin(angle) * PILLAR_RING, cos(angle) * PILLAR_RING, 0.65))
	if with_crates:
		for entry in CRATES:
			if entry[2] == 0:
				circles.append(Vector3(entry[0], entry[1], 0.7))
	return circles


static func build_environment(parent: Node3D, profile: Dictionary, profile_id: String) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.018, 0.032)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.26, 0.4)
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.07, 0.085, 0.14)
	environment.fog_density = 0.02
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 0.92
	environment.glow_enabled = profile["glow"]
	environment.glow_intensity = 0.6
	# Hacimsel sis ve SSAO yalnızca PC'deki Forward+ renderer'da vardır.
	if RenderingServer.get_current_rendering_method() == "forward_plus" and profile_id == "high":
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.025
		environment.ssao_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	parent.add_child(world)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 38, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = profile["shadows"]
	# Oda küçük: iki bölme ve kısa mesafe daha az çizim, daha keskin gölge verir.
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 40.0
	parent.add_child(moon)


## Renk, normal ve ORM dokularından oluşan taş malzemesi.
static func pbr(kind: String, tint: Color) -> ORMMaterial3D:
	var material := ORMMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = load("res://assets/textures/%s_diff.jpg" % kind)
	material.normal_enabled = true
	material.normal_texture = load("res://assets/textures/%s_nor_gl.jpg" % kind)
	material.ao_enabled = true
	material.ao_light_affect = 0.5
	material.orm_texture = load("res://assets/textures/%s_arm.jpg" % kind)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


static func _flat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static func _add_collider(body: StaticBody3D, shape: Shape3D, at: Vector3, yaw: float = 0.0) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	collider.rotation.y = yaw
	body.add_child(collider)


static func _box_shape(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


## Odayı kurar ve meşale ışıklarını döndürür. solid: duvar ve sütunlar geçilemez.
static func build_room(parent: Node3D, profile: Dictionary, solid: bool) -> Array[OmniLight3D]:
	var body: StaticBody3D = null
	if solid:
		body = StaticBody3D.new()
		parent.add_child(body)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var trim := pbr("trim", Color(1.25, 1.2, 1.25))
	_build_floor(parent)
	_build_walls(parent, body, trim, rng)
	var torches := _build_torches(parent, profile)
	_build_pillars(parent, body, trim)
	_build_crates(parent, body)
	_build_rubble(parent, rng)
	return torches


static func _build_floor(parent: Node3D) -> void:
	# Zemin 4 m'lik parçalıdır: her parça yalnızca kendine ulaşan ışıkları hesaplar.
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(4, 4)
	var material := pbr("floor", Color(0.8, 0.77, 0.78))
	material.uv1_scale = Vector3(2, 2, 2)
	for x in 8:
		for z in 8:
			var tile := add_mesh(parent, mesh, material, Vector3(x * 4.0 - 14.0, 0, z * 4.0 - 14.0))
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build_walls(parent: Node3D, body: StaticBody3D, trim: Material, rng: RandomNumberGenerator) -> void:
	var stonework := pbr("wall", Color(0.82, 0.76, 0.76))
	var iron := _flat(Color(0.09, 0.085, 0.09), 0.5, 0.8)
	var cloth := _flat(Color(0.4, 0.045, 0.06), 0.95)
	cloth.vertex_color_use_as_albedo = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rod := CylinderMesh.new()
	rod.top_radius = 0.035
	rod.bottom_radius = 0.035
	rod.height = 1.6
	var vine := 0
	var leaves: Material = null
	for side in 4:
		var far := side >= 2
		var height := FAR_HEIGHT if far else NEAR_HEIGHT
		var holder := Node3D.new()
		holder.rotation.y = side * PI / 2.0
		holder.position = Vector3(sin(holder.rotation.y), 0, cos(holder.rotation.y)) * WALL_AT
		parent.add_child(holder)
		# Yerel -Z odanın içine bakar.
		for part in 4:
			var x := part * 8.0 - 12.0
			add_mesh(holder, Meshes.block(Vector3(8, height, 1), 2.6, part * 8.0), stonework, Vector3(x, height / 2.0, 0))
			add_mesh(holder, Meshes.block(Vector3(8, 0.22, 1.2), 2.0, part * 8.0), trim, Vector3(x, height + 0.11, 0))
			add_mesh(holder, Meshes.block(Vector3(8, 0.3, 1.16), 2.0, part * 8.0), trim, Vector3(x, 0.15, 0))
		if body:
			_add_collider(body, _box_shape(Vector3(32, 4.0, 1)), holder.position + Vector3(0, 2.0, 0), holder.rotation.y)
		if not far:
			continue
		var buttress := Meshes.block(Vector3(0.9, FAR_HEIGHT + 0.45, 0.5), 2.0)
		for x in [-15.0, -8.0, 0.0, 8.0, 15.0]:
			add_mesh(holder, buttress, trim, Vector3(x, (FAR_HEIGHT + 0.45) / 2.0, -0.7))
			if body:
				var at: Vector3 = holder.transform * Vector3(x, 1.8, -0.7)
				_add_collider(body, _box_shape(Vector3(0.9, 3.6, 0.5)), at, holder.rotation.y)
		for x in [-4.0, 4.0]:
			var banner := add_mesh(holder, Meshes.banner(1.4, 2.4, rng), cloth, Vector3(x, 3.25, -0.6))
			banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bar := add_mesh(holder, rod, iron, Vector3(x, 3.27, -0.6))
			bar.rotation.z = PI / 2.0
		for x in [-12.6, -10.4, -1.7, 6.0, 11.3, 13.2]:
			var plant: Node3D = VINES[vine % VINES.size()].instantiate()
			vine += 1
			plant.position = Vector3(x + rng.randf_range(-0.4, 0.4), FAR_HEIGHT - rng.randf_range(0.1, 0.4), -0.63)
			plant.rotation.y = PI
			for node in plant.find_children("*", "MeshInstance3D", true, false):
				var instance := node as MeshInstance3D
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				# Lanetli zindana uygun, soluk yaprak tonu.
				if leaves == null:
					leaves = instance.mesh.surface_get_material(0).duplicate()
					(leaves as BaseMaterial3D).albedo_color = Color(0.22, 0.3, 0.13)
				instance.material_override = leaves
			holder.add_child(plant)


static func _build_pillars(parent: Node3D, body: StaticBody3D, trim: Material) -> void:
	var pillar := Meshes.lathe(PackedVector2Array([
		Vector2(0.78, 0.0), Vector2(0.78, 0.22), Vector2(0.64, 0.3), Vector2(0.52, 0.44),
		Vector2(0.45, 2.7), Vector2(0.58, 2.84), Vector2(0.58, 2.94), Vector2(0.7, 3.04), Vector2(0.7, 3.3),
	]), 8, 2.0)
	var pillar_shape := CylinderShape3D.new()
	pillar_shape.radius = 0.65
	pillar_shape.height = 3.3
	for i in 8:
		var angle := i * TAU / 8.0
		var base := Vector3(sin(angle), 0, cos(angle)) * PILLAR_RING
		var column := add_mesh(parent, pillar, trim, base)
		column.rotation.y = angle - PI / 8.0
		if body:
			_add_collider(body, pillar_shape, base + Vector3(0, 1.65, 0))


## Meşale yerleri: [tutamağın konumu, duvardan/sütundan dışarı bakan yön].
## Sıra önemlidir: profil, listenin başından kaç meşale yakılacağını belirler.
static func _torch_spots(count: int) -> Array:
	# Uzak duvarların payandaları (kameranın karşısındaki iki duvar).
	var walls := [
		[Vector3(-8.0, 0, -14.3), Vector3.BACK], [Vector3(-14.3, 0, -8.0), Vector3.RIGHT],
		[Vector3(8.0, 0, -14.3), Vector3.BACK], [Vector3(-14.3, 0, 8.0), Vector3.RIGHT],
	]
	var pillars := []
	# Önce çapraz sütunlar, ardından eksendekiler.
	for i in [5, 1, 3, 7, 4, 6, 0, 2]:
		var angle: float = i * TAU / 8.0
		var outward := Vector3(sin(angle), 0, cos(angle))
		pillars.append([outward * (PILLAR_RING - 0.72), -outward])
	var wall_count := count / 2 if count < 6 else (2 if count < 8 else 4)
	return walls.slice(0, wall_count) + pillars.slice(0, count - wall_count)


static func _build_torches(parent: Node3D, profile: Dictionary) -> Array[OmniLight3D]:
	var torches: Array[OmniLight3D] = []
	var iron := _flat(Color(0.1, 0.09, 0.09), 0.45, 0.85)
	var wood := _flat(Color(0.12, 0.07, 0.045), 0.85)
	var handle := CylinderMesh.new()
	handle.top_radius = 0.05
	handle.bottom_radius = 0.035
	handle.height = 0.55
	var cup := CylinderMesh.new()
	cup.top_radius = 0.13
	cup.bottom_radius = 0.06
	cup.height = 0.16
	var arm := Meshes.block(Vector3(0.07, 0.07, 0.32), 1.0)
	var flame := _flame_mesh()
	var halo := _halo_mesh()
	var spots := _torch_spots(int(profile["torches"]))
	for i in spots.size():
		var mount: Vector3 = spots[i][0]
		var facing: Vector3 = spots[i][1]
		add_mesh(parent, handle, wood, mount + Vector3(0, 2.05, 0))
		add_mesh(parent, cup, iron, mount + Vector3(0, 2.38, 0))
		var bracket := add_mesh(parent, arm, iron, mount - facing * 0.15 + Vector3(0, 2.02, 0))
		bracket.rotation.y = atan2(facing.x, facing.z)
		for part in [[flame, 2.7], [halo, 2.65]]:
			var effect := add_mesh(parent, part[0], null, mount + Vector3(0, part[1], 0))
			effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torch := OmniLight3D.new()
		torch.position = mount + facing * 0.35 + Vector3(0, 2.7, 0)
		torch.light_color = Color(1.0, 0.56, 0.22)
		torch.omni_range = 9.5
		# Nokta ışık gölgesi pahalıdır: sayısını profil belirler.
		torch.shadow_enabled = profile["shadows"] and i < int(profile["torch_shadows"])
		parent.add_child(torch)
		torches.append(torch)
	return torches


static func _flame_mesh() -> QuadMesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.noise = noise
	var material := ShaderMaterial.new()
	material.shader = FlameShader
	material.set_shader_parameter("noise", texture)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.55, 0.85)
	mesh.material = material
	return mesh


static func _soft_dot(size: int) -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = size
	dot.height = size
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	return dot


## Alevin çevresindeki sıcak ışık halesi.
static func _halo_mesh() -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.disable_fog = true
	material.albedo_color = Color(1.0, 0.42, 0.1, 0.16)
	material.albedo_texture = _soft_dot(64)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.5, 1.5)
	mesh.material = material
	return mesh


static func _build_crates(parent: Node3D, body: StaticBody3D) -> void:
	var shape := _box_shape(Vector3(1.08, 1.06, 1.08))
	for entry in CRATES:
		var crate: Node3D = CRATE.instantiate()
		crate.position = Vector3(entry[0], entry[2] * 1.06, entry[1])
		crate.rotation.y = entry[3]
		parent.add_child(crate)
		if body and entry[2] == 0:
			_add_collider(body, shape, crate.position + Vector3(0, 0.53, 0), entry[3])


## Duvar ve sütun diplerine dökülmüş taş parçaları; tek çizim çağrısı.
static func _build_rubble(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var material := pbr("trim", Color(1.2, 1.15, 1.15))
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(0.8, 0.8, 0.8)
	var places: Array[Transform3D] = []
	var scatter := func(center: Vector3, spread: float, amount: int, largest: float) -> void:
		for i in amount:
			var size := rng.randf_range(0.06, largest) * rng.randf_range(0.5, 1.0)
			var at := center + Vector3(rng.randfn(0.0, spread), size * 0.2, rng.randfn(0.0, spread))
			at.x = clampf(at.x, -14.85, 14.85)
			at.z = clampf(at.z, -14.85, 14.85)
			var basis := Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6))
			places.append(Transform3D(basis.scaled(Vector3(size, size * 0.7, size)), at))
	for i in 28:
		var along := rng.randf_range(-13.0, 13.0)
		var side := i % 4
		var edge := 14.6 if side < 2 else -14.6
		var center := Vector3(along, 0, edge) if side % 2 == 0 else Vector3(edge, 0, along)
		scatter.call(center, 0.45, 9, 0.5)
	for i in 8:
		var angle := i * TAU / 8.0 + 0.35
		scatter.call(Vector3(sin(angle), 0, cos(angle)) * 8.1, 0.25, 6, 0.28)
	# Zemine seyrek çakıl
	for i in 90:
		scatter.call(Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-13, 13)), 0.2, 1, 0.1)

	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = Meshes.rock(rng)
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var rubble := MultiMeshInstance3D.new()
	rubble.multimesh = multi
	rubble.material_override = material
	rubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rubble)


static func flicker(torches: Array[OmniLight3D], time: float) -> void:
	for i in torches.size():
		torches[i].light_energy = 2.4 + sin(time * 9.0 + i * 2.1) * 0.35 + sin(time * 23.0 + i) * 0.15


static func build_embers(parent: Node3D, profile: Dictionary) -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(9, 0.2, 9)
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.1
	process.gravity = Vector3(0.1, 0.15, 0)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark.albedo_color = Color(1.0, 0.5, 0.15)
	# Kare yerine yumuşak kenarlı, yuvarlak kor.
	spark.albedo_texture = _soft_dot(32)
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quad := QuadMesh.new()
	quad.size = Vector2(0.045, 0.045)
	quad.material = spark
	var embers := GPUParticles3D.new()
	embers.amount = profile["particles"]
	embers.lifetime = 5.0
	embers.preprocess = 5.0
	embers.process_material = process
	embers.draw_pass_1 = quad
	embers.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	parent.add_child(embers)
