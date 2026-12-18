extends SurvivalController

const RISK_PENALTY := 4.0
const MOVE_PENALTY := 0.05


func choose_action(observation: Dictionary) -> Dictionary:
	if rng == null:
		reset(agent_id, 0)
	var self_info: Dictionary = observation.get("self", {})
	var self_pos: Vector2i = self_info.get("position", Vector2i.ZERO)
	var self_health: int = int(self_info.get("health", 0))

	var food_positions: Array[Vector2i] = []
	var threats: Array[Dictionary] = []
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
			if cell_agent is Dictionary:
				var agent_info: Dictionary = cell_agent
				var target_health: int = int(agent_info.get("health", 0))
				var target_id: int = int(agent_info.get("id", -1))
				if target_health > self_health:
					threats.append({"position": pos, "health": target_health})
				elif target_id >= 0 and target_health < self_health:
					if _manhattan(pos, self_pos) == 1:
						if weaker_target.is_empty() or target_health < int(weaker_target.get("health", 999999)):
							weaker_target = {"id": target_id, "health": target_health}
				continue
			if _manhattan(pos, self_pos) == 1 and String(cell.get("terrain", "wall")) == "floor":
				moves.append({"direction": pos - self_pos, "position": pos})
			if bool(cell.get("has_food", false)) and String(cell.get("terrain", "wall")) == "floor" and cell_agent == null:
				food_positions.append(pos)

	if food_positions.is_empty() and not weaker_target.is_empty():
		return {"type": "attack", "target_id": weaker_target["id"]}

	var wait_score := _score_cell(self_pos, self_pos, food_positions, threats)
	var best_action: Dictionary = {"type": "wait"}
	var best_score := wait_score
	for move in moves:
		var pos: Vector2i = move["position"]
		var score := _score_cell(pos, self_pos, food_positions, threats) - MOVE_PENALTY
		if score > best_score + 0.0001:
			best_score = score
			best_action = {"type": "move", "direction": move["direction"]}

	if best_action.get("type", "") == "move":
		return best_action

	if not weaker_target.is_empty():
		return {"type": "attack", "target_id": weaker_target["id"]}

	if food_positions.is_empty() and threats.is_empty() and not moves.is_empty():
		var chosen: Dictionary = moves[rng.randi_range(0, moves.size() - 1)]
		return {"type": "move", "direction": chosen["direction"]}
	return best_action


func _score_cell(candidate: Vector2i, self_pos: Vector2i,
		food_positions: Array[Vector2i], threats: Array[Dictionary]) -> float:
	var score := 0.0
	if not food_positions.is_empty():
		var best := 100000
		for food_pos in food_positions:
			best = mini(best, _manhattan(candidate, food_pos))
		score -= float(best)
	else:
		score += 0.0
	for threat in threats:
		var threat_pos: Vector2i = threat["position"]
		if _manhattan(candidate, threat_pos) <= 1:
			score -= RISK_PENALTY
	if candidate == self_pos:
		score += 0.0
	return score


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
