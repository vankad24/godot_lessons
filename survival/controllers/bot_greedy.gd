extends SurvivalController

const DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]


func choose_action(observation: Dictionary) -> Dictionary:
	if rng == null:
		reset(agent_id, 0)
	var self_info: Dictionary = observation.get("self", {})
	var self_pos: Vector2i = self_info.get("position", Vector2i.ZERO)
	var self_health: int = int(self_info.get("health", 0))

	var food_positions: Array[Vector2i] = []
	var moves: Array[Dictionary] = []
	var weaker_target: Dictionary = {}
	var cells: Variant = observation.get("visible_cells", [])
	if cells is Array:
		for cell_value in cells:
			if not (cell_value is Dictionary):
				continue
			var cell: Dictionary = cell_value
			var pos: Vector2i = cell.get("position", Vector2i.ZERO)
			var cell_agent: Variant = cell.get("agent", null)
			if bool(cell.get("has_food", false)) and String(cell.get("terrain", "wall")) == "floor" and cell_agent == null:
				food_positions.append(pos)
			if _manhattan(pos, self_pos) != 1:
				continue
			if cell_agent is Dictionary:
				var agent_info: Dictionary = cell_agent
				var target_id: int = int(agent_info.get("id", -1))
				var target_health: int = int(agent_info.get("health", 0))
				if target_id >= 0 and target_health < self_health:
					if weaker_target.is_empty() or target_health < int(weaker_target.get("health", 999999)):
						weaker_target = {"id": target_id, "health": target_health}
				continue
			if String(cell.get("terrain", "wall")) == "floor":
				moves.append({"direction": pos - self_pos, "position": pos})

	var target_food: Variant = _nearest_food(self_pos, food_positions)
	if target_food != null:
		var target_food_pos: Vector2i = target_food
		var current_distance := _manhattan(self_pos, target_food_pos)
		var best_move: Dictionary = {}
		var best_distance := current_distance
		for move in moves:
			var move_pos: Vector2i = move["position"]
			var distance := _manhattan(move_pos, target_food_pos)
			if distance < best_distance:
				best_distance = distance
				best_move = move
		if not best_move.is_empty():
			return {"type": "move", "direction": best_move["direction"]}

	if not weaker_target.is_empty():
		return {"type": "attack", "target_id": weaker_target["id"]}

	if not moves.is_empty():
		var chosen: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
		return {"type": "move", "direction": chosen["direction"]}
	return {"type": "wait"}


func _nearest_food(self_pos: Vector2i, food_positions: Array[Vector2i]) -> Variant:
	if food_positions.is_empty():
		return null
	var best: Vector2i = food_positions[0]
	var best_distance := _manhattan(self_pos, best)
	for i in range(1, food_positions.size()):
		var pos := food_positions[i]
		var distance := _manhattan(self_pos, pos)
		if distance < best_distance or (distance == best_distance and (pos.y < best.y or (pos.y == best.y and pos.x < best.x))):
			best = pos
			best_distance = distance
	return best


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
