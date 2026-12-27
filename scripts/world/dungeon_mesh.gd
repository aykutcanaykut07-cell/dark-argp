extends RefCounted
## Zindan parçalarının ağ üreticileri. Doku koordinatları metre ölçeğindedir;
## böylece pahalı triplanar örneklemeye gerek kalmaz.


static func _quad(st: SurfaceTool, corners: Array[Vector3], uvs: Array[Vector2], normal: Vector3) -> void:
	# Köşe sırası dışarıdan bakınca: sol üst, sağ üst, sağ alt, sol alt.
	for index in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.set_uv(uvs[index])
		st.add_vertex(corners[index])


## Alt yüzü olmayan kutu. texel: bir doku tekrarının metre cinsinden boyu.
static func block(size: Vector3, texel: float, u_offset: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size / 2.0
	var faces := [
		[Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP],
		[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP],
		[Vector3.UP, Vector3.FORWARD],
	]
	for face in faces:
		var normal: Vector3 = face[0]
		var up: Vector3 = face[1]
		var right := up.cross(normal)
		var width := absf(right.dot(size))
		var height := absf(up.dot(size))
		var center := normal * absf(normal.dot(half))
		var r := right * width / 2.0
		var u := up * height / 2.0
		var corners: Array[Vector3] = [center - r + u, center + r + u, center + r - u, center - r - u]
		var u0 := u_offset / texel
		var u1 := u0 + width / texel
		var v1 := height / texel
		var uvs: Array[Vector2] = [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, v1), Vector2(u0, v1)]
		_quad(st, corners, uvs, normal)
	st.generate_tangents()
	return st.commit()


## Düz yüzlü döner gövde. profile: alttan üste (yarıçap, yükseklik) noktaları.
static func lathe(profile: PackedVector2Array, sides: int, texel: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := profile[profile.size() - 1]
	var reference := 0.0
	for point in profile:
		reference = maxf(reference, point.x)
	for side in sides:
		var a0 := side * TAU / sides
		var a1 := (side + 1) * TAU / sides
		var d0 := Vector3(sin(a0), 0, cos(a0))
		var d1 := Vector3(sin(a1), 0, cos(a1))
		var u0 := a0 * reference / texel
		var u1 := a1 * reference / texel
		for i in profile.size() - 1:
			var low := profile[i]
			var high := profile[i + 1]
			var corners: Array[Vector3] = [
				d0 * high.x + Vector3(0, high.y, 0), d1 * high.x + Vector3(0, high.y, 0),
				d1 * low.x + Vector3(0, low.y, 0), d0 * low.x + Vector3(0, low.y, 0),
			]
			var v_high := (top.y - high.y) / texel
			var v_low := (top.y - low.y) / texel
			var uvs: Array[Vector2] = [Vector2(u0, v_high), Vector2(u1, v_high), Vector2(u1, v_low), Vector2(u0, v_low)]
			var normal := (corners[3] - corners[0]).cross(corners[1] - corners[0])
			if normal.length_squared() < 0.000001:
				normal = (corners[3] - corners[1]).cross(corners[2] - corners[1])
			_quad(st, corners, uvs, normal.normalized())
		# Üst kapak
		for point in [Vector3(0, top.y, 0), d1 * top.x + Vector3(0, top.y, 0), d0 * top.x + Vector3(0, top.y, 0)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(point.x, point.z) / texel)
			st.add_vertex(point)
	st.generate_tangents()
	return st.commit()


## Köşeli, düzensiz bir taş parçası (yaklaşık 1 m çapında).
static func rock(rng: RandomNumberGenerator) -> ArrayMesh:
	var points: Array[Vector3] = [
		Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
	]
	for i in points.size():
		points[i] *= rng.randf_range(0.35, 0.55)
		points[i] += Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.12, 0.12))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in [0, 1]:
		for x in [2, 3]:
			for z in [4, 5]:
				var a := points[y]
				var b := points[x]
				var c := points[z]
				var outward := a + b + c
				var normal := (c - a).cross(b - a)
				if normal.dot(outward) < 0.0:
					var swap := b
					b = c
					c = swap
					normal = -normal
				for vertex in [a, b, c]:
					st.set_normal(normal.normalized())
					st.add_vertex(vertex)
	return st.commit()


## Alt kenarı yırtık, hafif dalgalı sancak. Kenar şeritleri köşe rengiyle verilir.
static func banner(width: float, height: float, rng: RandomNumberGenerator) -> ArrayMesh:
	const COLUMNS := 8
	const ROWS := 8
	var tears := PackedFloat32Array()
	for x in COLUMNS + 1:
		tears.append(rng.randf_range(0.0, 0.35))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(x: int, y: int) -> Vector3:
		var s := float(x) / COLUMNS
		var t := float(y) / ROWS
		var drop := t * (height - tears[x] * t)
		return Vector3((s - 0.5) * width, -drop, -sin(s * PI * 3.0) * 0.07 * t - 0.02)
	for y in ROWS:
		for x in COLUMNS:
			var color := Color(1.0, 1.0, 1.0)
			if x == 1 or x == COLUMNS - 2:
				color = Color(2.6, 2.4, 0.9)
			# Ön yüz -Z yönüne bakar.
			var cells := [[x + 1, y], [x, y], [x, y + 1], [x + 1, y], [x, y + 1], [x + 1, y + 1]]
			for cell in cells:
				st.set_color(color)
				st.set_uv(Vector2(float(cell[0]) / COLUMNS, float(cell[1]) / ROWS))
				st.add_vertex(point.call(cell[0], cell[1]))
	st.generate_normals()
	return st.commit()
