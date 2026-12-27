extends RefCounted
## Test sahnelerinin ortak zindan parçaları: ortam, oda, meşaleler, kıvılcımlar.


static func build_environment(parent: Node3D, profile: Dictionary, profile_id: String) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.035, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.22, 0.26, 0.4)
	environment.ambient_light_energy = 0.6
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.09, 0.1, 0.16)
	environment.fog_density = 0.018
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


static func stone(tint: Color, seed_value: int) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.45, 0.45, 0.45))
	ramp.set_color(1, Color.WHITE)
	var albedo := NoiseTexture2D.new()
	albedo.noise = noise
	albedo.seamless = true
	albedo.color_ramp = ramp
	var normal := NoiseTexture2D.new()
	normal.noise = noise
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 6.0
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = albedo
	material.normal_enabled = true
	material.normal_texture = normal
	material.roughness = 0.85
	material.uv1_triplanar = true
	material.uv1_scale = Vector3(0.3, 0.3, 0.3)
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


## Odayı kurar ve meşale ışıklarını döndürür. solid: duvar ve sütunlar geçilemez.
static func build_room(parent: Node3D, profile: Dictionary, solid: bool) -> Array[OmniLight3D]:
	var torches: Array[OmniLight3D] = []
	var body: StaticBody3D = null
	if solid:
		body = StaticBody3D.new()
		parent.add_child(body)

	# Zemin 4 m'lik parçalıdır: her parça yalnızca kendine ulaşan ışıkları hesaplar.
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(4, 4)
	var floor_material := stone(Color(0.32, 0.3, 0.3), 7)
	floor_material.uv1_triplanar = false
	floor_material.uv1_scale = Vector3.ONE
	for x in 8:
		for z in 8:
			var tile := add_mesh(parent, floor_mesh, floor_material, Vector3(x * 4.0 - 14.0, 0, z * 4.0 - 14.0))
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var wall_material := stone(Color(0.27, 0.26, 0.3), 19)
	var wall := BoxMesh.new()
	wall.size = Vector3(32, 2.0, 1)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(32, 4.0, 1)
	for i in 4:
		var angle := i * PI / 2.0
		var at := Vector3(sin(angle) * 15.5, 1.0, cos(angle) * 15.5)
		var instance := add_mesh(parent, wall, wall_material, at)
		instance.rotation.y = angle
		if body:
			_add_collider(body, wall_shape, at, angle)

	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.45
	pillar.bottom_radius = 0.6
	pillar.height = 3.2
	var pillar_shape := CylinderShape3D.new()
	pillar_shape.radius = 0.6
	pillar_shape.height = 3.2
	var flame := SphereMesh.new()
	flame.radius = 0.14
	flame.height = 0.36
	var flame_material := StandardMaterial3D.new()
	flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_material.albedo_color = Color(1.0, 0.55, 0.15)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.45, 0.1)
	flame_material.emission_energy_multiplier = 3.0

	var count: int = profile["torches"]
	for i in 8:
		var angle := i * TAU / 8.0
		var base := Vector3(sin(angle) * 7.5, 0, cos(angle) * 7.5)
		add_mesh(parent, pillar, wall_material, base + Vector3(0, 1.6, 0))
		if body:
			_add_collider(body, pillar_shape, base + Vector3(0, 1.6, 0))
		if i >= count:
			continue
		var light_at := base * 0.88 + Vector3(0, 2.4, 0)
		add_mesh(parent, flame, flame_material, light_at)
		var torch := OmniLight3D.new()
		torch.position = light_at
		torch.light_color = Color(1.0, 0.58, 0.25)
		torch.omni_range = 8.0
		# Nokta ışık gölgesi pahalıdır: sayısını profil belirler.
		torch.shadow_enabled = profile["shadows"] and i < int(profile["torch_shadows"])
		parent.add_child(torch)
		torches.append(torch)
	return torches


static func flicker(torches: Array[OmniLight3D], time: float) -> void:
	for i in torches.size():
		torches[i].light_energy = 2.2 + sin(time * 9.0 + i * 2.1) * 0.35 + sin(time * 23.0 + i) * 0.15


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
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	spark.albedo_texture = dot
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	quad.material = spark
	var embers := GPUParticles3D.new()
	embers.amount = profile["particles"]
	embers.lifetime = 5.0
	embers.preprocess = 5.0
	embers.process_material = process
	embers.draw_pass_1 = quad
	embers.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	parent.add_child(embers)
