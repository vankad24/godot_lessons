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

func _perlin_map(size: Vector2i) -> Array[Array]:
	var map: Array[Array] = _empty_map(size)
	
	return map
	
# признаю честно, функция сгенерирована ChatGpt 
func _kruskal_map(size: Vector2i) -> Array[Array]:
	var map: Array[Array] = _empty_map(size)

	# Координаты ячеек лабиринта.
	var cells: Array[Vector2i] = []

	for y in range(1, size.y - 1, 2):
		for x in range(1, size.x - 1, 2):
			cells.append(Vector2i(x, y))
			map[y][x] = 1

	if cells.is_empty():
		return map

	# Union-Find: родитель и ранг каждой ячейки.
	var parent: Array[int] = []
	var rank: Array[int] = []

	for i in range(cells.size()):
		parent.append(i)
		rank.append(0)

	# Рёбра между соседними ячейками.
	# x — индекс первой ячейки,
	# y — индекс второй ячейки,
	# z — индекс стены между ними в одномерном представлении карты.
	var edges: Array[Vector3i] = []

	var cell_cols := int((size.x - 1) / 2)

	for i in range(cells.size()):
		var cell := cells[i]

		# Сосед справа.
		if cell.x + 2 < size.x - 1:
			var wall_index := cell.y * size.x + cell.x + 1
			edges.append(Vector3i(i, i + 1, wall_index))

		# Сосед снизу.
		if cell.y + 2 < size.y - 1:
			var wall_index := (cell.y + 1) * size.x + cell.x
			edges.append(Vector3i(i, i + cell_cols, wall_index))

	# Случайный порядок обработки рёбер.
	edges.shuffle()

	# Обрабатываем рёбра, пока все ячейки не окажутся соединены.
	var connected := 0

	for edge in edges:
		var root_a := _kruskal_find(parent, edge.x)
		var root_b := _kruskal_find(parent, edge.y)

		# Ячейки ещё не соединены — объединяем их.
		if root_a != root_b:
			# Union by rank.
			if rank[root_a] < rank[root_b]:
				var temp := root_a
				root_a = root_b
				root_b = temp

			parent[root_b] = root_a

			if rank[root_a] == rank[root_b]:
				rank[root_a] += 1

			# Убираем стену между ячейками.
			var wall_index: int = edge.z
			var wall_x := wall_index % size.x
			var wall_y := int(wall_index / size.x)

			map[wall_y][wall_x] = 1

			connected += 1

			if connected == cells.size() - 1:
				break

	return map


func _kruskal_find(parent: Array[int], node: int) -> int:
	# Находим корень множества.
	var root := node

	while parent[root] != root:
		root = parent[root]

	# Сжатие путей.
	while parent[node] != node:
		var next_node: int = parent[node]
		parent[node] = root
		node = next_node

	return root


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
