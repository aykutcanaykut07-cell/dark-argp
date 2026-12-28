extends RefCounted
## Oda içinde engellerin çevresinden dolaşma (ızgara üzerinde A*).

const CELL := 0.5
const HALF := 29
const AGENT := 0.45

var _circles: Array[Vector3]
var _sight: Array[Vector3]
var _grid := AStarGrid2D.new()


## circles: yürüyüş engelleri, sight: görüşü kesenler; (x, z, yarıçap).
func _init(circles: Array[Vector3], sight: Array[Vector3]) -> void:
	_circles = circles
	_sight = sight
	_grid.region = Rect2i(-HALF, -HALF, HALF * 2 + 1, HALF * 2 + 1)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(-HALF, HALF + 1):
		for z in range(-HALF, HALF + 1):
			var at := Vector2(x, z) * CELL
			for circle in _circles:
				if at.distance_to(Vector2(circle.x, circle.y)) < circle.z + AGENT:
					_grid.set_point_solid(Vector2i(x, z))
					break


static func _segment_hits(a: Vector2, b: Vector2, circles: Array[Vector3], padding: float) -> bool:
	for circle in circles:
		var center := Vector2(circle.x, circle.y)
		var closest := Geometry2D.get_closest_point_to_segment(center, a, b)
		if closest.distance_to(center) < circle.z + padding:
			return true
	return false


func can_walk(from: Vector3, to: Vector3) -> bool:
	return not _segment_hits(Vector2(from.x, from.z), Vector2(to.x, to.z), _circles, AGENT * 0.8)


func can_see(from: Vector3, to: Vector3) -> bool:
	return not _segment_hits(Vector2(from.x, from.z), Vector2(to.x, to.z), _sight, 0.0)


func _free_cell(at: Vector3) -> Vector2i:
	var cell := Vector2i(clampi(roundi(at.x / CELL), -HALF, HALF), clampi(roundi(at.z / CELL), -HALF, HALF))
	if not _grid.is_point_solid(cell):
		return cell
	for ring in range(1, 5):
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				var other := cell + Vector2i(x, z)
				if _grid.region.has_point(other) and not _grid.is_point_solid(other):
					return other
	return cell


## Hedefe giderken sıradaki nokta.
func next_point(from: Vector3, to: Vector3) -> Vector3:
	if can_walk(from, to):
		return to
	var path := _grid.get_id_path(_free_cell(from), _free_cell(to))
	if path.size() < 2:
		return to
	# Doğrudan yürünebilen en uzak nokta seçilir: yol köşeli görünmez.
	for i in range(path.size() - 1, 0, -1):
		var point := Vector3(path[i].x * CELL, 0.0, path[i].y * CELL)
		if can_walk(from, point):
			return point
	return Vector3(path[1].x * CELL, 0.0, path[1].y * CELL)
