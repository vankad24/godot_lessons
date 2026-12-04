extends Node


func _empty_map(size: Vector2i) -> Array[Array]:
	var map: Array[Array] = []
	for y in size.y:
		map.append([])
		map[y].resize(size.x)
		for x in size.x:
			map[y][x] = 0
	
	return map
		

func _random_map(size: Vector2i) -> Array[Array]:
	var map: Array[Array] = _empty_map(size)
	for y in size.y:
		for x in size.x:
			if randf() < 0.8:
				map[y][x] = 1
	
	return map
	
func _get_random_free_cell(map: Array[Array]) -> Vector2i:
	var cells: Array[Vector2i] = []
	for y in map.size():
		for x in map[0].size():
			if map[y][x] > 0:
				cells.append(Vector2i(x, y))
	return cells[randi_range(0, cells.size())] if not cells.is_empty() else Vector2i(-1,-1)

var neighbours = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)
]

	
func _decorate(map: Array[Array], decorate_chance: float) -> Array[Array]:
	for y in range(1, map.size()-1):
		for x in range(1, map[0].size()-1):
			if map[y][x] > 0:
				var pos = Vector2i(x, y)
				var count = 0
				for nb in neighbours:
					var nb_pos = pos + nb
					if map[nb_pos.y][nb_pos.x] == 1:
						count +=1
					if count == neighbours.size():
						if randf() < decorate_chance:
							map[pos.y][pos.x] = 2
				
	return map
		
		

func _ready() -> void:
	pass # Replace with function body.

func _process(delta: float) -> void:
	pass
