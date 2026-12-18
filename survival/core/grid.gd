class_name Grid
extends RefCounted

const DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

var width: int
var height: int
var walls: PackedByteArray


func _init(w: int, h: int) -> void:
	width = w
	height = h
	walls = PackedByteArray()
	walls.resize(maxi(0, w * h))
	for i in range(walls.size()):
		walls[i] = 0


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < width and pos.y < height


func index(pos: Vector2i) -> int:
	return pos.y * width + pos.x


func is_wall(pos: Vector2i) -> bool:
	if not in_bounds(pos):
		return false
	return walls[index(pos)] != 0


func set_wall(pos: Vector2i, value: bool) -> void:
	if in_bounds(pos):
		walls[index(pos)] = 1 if value else 0


func is_floor(pos: Vector2i) -> bool:
	return in_bounds(pos) and walls[index(pos)] == 0


func floor_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(height):
		for x in range(width):
			var pos := Vector2i(x, y)
			if is_floor(pos):
				result.append(pos)
	return result


func passable_neighbors(pos: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir in DIRS:
		var next := pos + dir
		if is_floor(next):
			result.append(next)
	return result


func cells_in_manhattan_radius(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if radius < 0:
		return result
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if absi(x - center.x) + absi(y - center.y) > radius:
				continue
			var pos := Vector2i(x, y)
			if in_bounds(pos):
				result.append(pos)
	return result
