class_name MapGenerator
extends RefCounted

const MAX_ATTEMPTS := 100


static func generate(state: GameState) -> void:
	var config := state.config
	var required := config.agents_count + config.food_count
	var generated := false
	for attempt in range(MAX_ATTEMPTS):
		_fill_walls(state, config.wall_density)
		_keep_connected_floor(state)
		var floors := state.grid.floor_cells()
		if floors.size() >= required:
			generated = true
			break
	if not generated:
		push_error("MapGenerator: не удалось сгенерировать связную карту с достаточным числом клеток пола")
		return

	var cells := state.grid.floor_cells()
	_shuffle(cells, state.streams.spawn)

	state.agents.clear()
	state.food.clear()

	var agent_count := mini(config.agents_count, cells.size())
	for i in range(agent_count):
		var agent := AgentState.new()
		agent.id = i
		agent.position = cells[i]
		agent.health = config.start_health
		agent.energy = config.start_energy
		agent.alive = true
		agent.survived_ticks = -1
		state.agents[i] = agent

	var remaining: Array[Vector2i] = []
	for i in range(agent_count, cells.size()):
		remaining.append(cells[i])
	_shuffle(remaining, state.streams.food)
	var food_to_place := mini(config.food_count, remaining.size())
	for i in range(food_to_place):
		state.food[remaining[i]] = true


static func _fill_walls(state: GameState, density: float) -> void:
	var grid := state.grid
	for y in range(grid.height):
		for x in range(grid.width):
			var pos := Vector2i(x, y)
			grid.set_wall(pos, state.streams.map.randf() < density)


static func _keep_connected_floor(state: GameState) -> void:
	var grid := state.grid
	var start := Vector2i(-1, -1)
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.is_floor(Vector2i(x, y)):
				start = Vector2i(x, y)
				break
		if start.x >= 0:
			break
	if start.x < 0:
		return

	var visited := PackedByteArray()
	visited.resize(grid.width * grid.height)
	for i in range(visited.size()):
		visited[i] = 0
	var queue: Array[Vector2i] = [start]
	visited[grid.index(start)] = 1
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for neighbor in grid.passable_neighbors(current):
			var idx := grid.index(neighbor)
			if visited[idx] == 0:
				visited[idx] = 1
				queue.append(neighbor)
	for y in range(grid.height):
		for x in range(grid.width):
			var pos := Vector2i(x, y)
			if grid.is_floor(pos) and visited[grid.index(pos)] == 0:
				grid.set_wall(pos, true)


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = items[i]
		items[i] = items[j]
		items[j] = tmp
